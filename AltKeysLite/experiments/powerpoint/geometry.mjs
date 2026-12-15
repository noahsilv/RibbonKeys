// Selection-relative geometry for a possible PowerPoint add-in.
// This module is pure. It cannot access Office, the keyboard, or the network.
const rules = new Map([
  ["left",       ["left", "width",  0]],
  ["center",     ["left", "width",  0.5]],
  ["right",      ["left", "width",  1]],
  ["top",        ["top", "height",  0]],
  ["middle",     ["top", "height",  0.5]],
  ["bottom",     ["top", "height",  1]],
  ["horizontal", ["left", "width",  null]],
  ["vertical",   ["top", "height",  null]]
]);

/** Return only the changed axis for each id. Validate every object first.
 * The caller must supply normalized, unrotated shapes from the same slide.
 * Deliberately reject selections outside this small pilot's supported domain.
 */
export function planAlignment(selection, command) {
  if (!rules.has(command)) throw new RangeError("Unknown alignment command");
  const [axis, extent, fraction] = rules.get(command);
  const distribute = fraction === null;
  if (!Array.isArray(selection) || selection.length < (distribute ? 3 : 2)) {
    throw new RangeError("Select at least " + (distribute ? "three" : "two") + " shapes");
  }
  const identities = new Set();
  const slide = selection[0]?.slide;
  for (const shape of selection) {
    if (!shape || !shape.id || !slide || shape.slide !== slide || identities.has(shape.id)) {
      throw new RangeError("Use distinct shapes on one slide");
    }
    identities.add(shape.id);
    if (shape.kind !== "shape" || shape.rotation !== 0 || shape.locked !== false ||
        ![shape.left,shape.top,shape.width,shape.height].every(Number.isFinite) ||
        !(shape.width > 0 && shape.height > 0)) {
      throw new RangeError("Unsupported, locked or rotated shape");
    }
  }
  const low = Math.min(...selection.map(s => s[axis]));
  const high = Math.max(...selection.map(s => s[axis] + s[extent]));
  if (!Number.isFinite(high - low)) throw new RangeError("Invalid span");
  if (!distribute) {
    return selection.map(s => ({id: s.id, [axis]: low + (high - low - s[extent]) * fraction}));
  }

  const ordered = [...selection].sort((a, b) => a[axis] - b[axis]);
  const last = ordered[ordered.length - 1];
  if (high !== last[axis] + last[extent] ||
      ordered.some((s,i) => i > 0 && s[axis] === ordered[i-1][axis])) {
    throw new RangeError("Ambiguous distribution order");
  }
  const occupied = ordered.reduce((result, s) => result + s[extent], 0);
  const gap = (high - low - occupied) / (ordered.length - 1);
  if (gap < -1e-7) throw new RangeError("Outer edges leave insufficient room");
  let cursor = low;
  const positions = new Map();
  for (const s of ordered) {
    positions.set(s.id, s === last ? s[axis] : cursor);
    cursor += s[extent] + Math.max(gap, 0);
  }
  return selection.map(s => ({id:s.id, [axis]:positions.get(s.id)}));
}
