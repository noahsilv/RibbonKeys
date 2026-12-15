# PowerPoint on a managed Mac

## Recommended pilot

Use a **PowerPoint add-in** with a custom ribbon tab and eight icon buttons. Ask Office for a short unused tab KeyTip and letters L, C, R, T, M, B, H and V. Office owns the Option or Shift+Option trigger when enabled in its settings. It can change conflicting letters. A custom button can also open a focused task pane with a searchable icon list. Keep a single Option handler in each host.

This folder contains a geometry prototype and a local test. It has no add-in manifest, network access, native input listener or deployment. Nothing here has been sideloaded or approved by an organization.

```sh
node experiments/powerpoint/test-geometry.mjs
```

[The input and expected coordinates](native.json) come from nine disposable PowerPoint slides. I used **Arrange → Align or Distribute** on eight slides and kept the ninth unchanged. Shapes A, B and C have different sizes. Coordinates are in points. The control makes it possible to distinguish equal edge gaps from equal distances between object centers. Horizontal gaps measured 108 points and vertical gaps measured 39.6 points.

[planAlignment](geometry.mjs) accepts normalized shape metadata and returns one coordinate per ID. The [tests](test-geometry.mjs) cover three selection orders, six alignments, two equal-gap distributions, invalid selections and additional shapes. This is an offline comparison with native results for a limited set of inputs.

### Connecting a future add-in

1. Use the [Microsoft 365 unified manifest](https://learn.microsoft.com/en-us/office/dev/add-ins/develop/unified-manifest-overview). [Custom KeyTips](https://learn.microsoft.com/en-us/office/dev/add-ins/design/add-custom-key-tips) work on Mac starting with Office 16.107 for supported Word, PowerPoint and Excel add-ins. Put the important actions directly on the tab. Individual menu items cannot receive custom tips. Microsoft provides a [sample manifest](https://github.com/OfficeDev/Office-Add-in-samples/blob/main/Samples/office-keytips/manifest-localhost.json).
2. Check the [PowerPoint API requirement sets](https://learn.microsoft.com/en-us/javascript/api/requirement-sets/powerpoint/powerpoint-api-requirement-sets) at runtime. Reading the selection requires PowerPointApi 1.5. Position and size require 1.4. Rotation and slide dimensions require 1.10. Use a conservative API floor and disable unsupported selections. Office 16.115.3 on the test Mac exceeds these version minimums.
3. Request the minimum document permission needed to read selected geometry and write coordinates. Validate that selected shapes share one slide. Start with editable, unrotated shapes. Reject unknown editability, groups, connectors, ambiguous order or insufficient space. Require two shapes for selection alignment and three for distribution. Test text, rotations and explicit slide-relative mode separately before expanding scope.
4. Recheck IDs and geometry before committing. Apply the changed axis only, in one Office batch where possible. Reread the positions. Handle partial failures and validate Undo in the real host. Keep document data inside the add-in. No Graph access, telemetry or file uploads are needed. Static HTTPS hosting, Microsoft’s Office.js CDN and a permitted [tenant deployment](https://learn.microsoft.com/en-us/microsoft-365/admin/manage/manage-deployment-of-add-ins) are separate requirements.
5. Compare actual Office-hosted behavior with the same native controls, including slide scaling, protected documents, grouped selections and undo. Test the physical Option sequence independently.

### Why custom buttons

Microsoft’s [supported-control repository](https://github.com/OfficeDev/office-control-ids#instructions) lists all eight commands in its [PowerPoint web workbook](https://github.com/OfficeDev/office-control-ids/blob/main/PowerPoint/PowerPoint%20on%20the%20web%20Ribbon%20IDs.xlsx). The [Mac VBA list](https://learn.microsoft.com/en-us/office/vba/office-mac/idmsopowerpointmac) also has those identifiers. I found no equivalent Mac Office Add-in confirmation for all eight. The [manifest schema](https://learn.microsoft.com/en-us/microsoft-365/extensibility/schema/extension-common-custom-group-controls-item?view=m365-app-1.30#builtincontrolid) prohibits combining a built-in control ID with a custom KeyTip or action. Custom buttons give the pilot its own letters and testable commands.

### Other routes

- **Word and Excel** can expose selected commands through their supported JavaScript APIs and the same custom-tab pattern. The host controls existing native ribbon letters.
- **OneNote for Mac** has native KeyTips. The [OneNote JavaScript add-in platform](https://learn.microsoft.com/en-us/office/dev/add-ins/onenote/onenote-add-ins-programming-overview) currently targets OneNote on the web.
- **Outlook for Mac** can use a separate add-in-only XML manifest, [compose command](https://learn.microsoft.com/en-us/javascript/api/outlook/office.messagecompose) and focused task pane. Custom Office KeyTips have different host support. Do not promise a bare Option sequence in Outlook.
- **Mac App Store** distribution requires App Sandbox. Apple [restricts cross-app control](https://developer.apple.com/documentation/security/protecting-user-data-with-app-sandbox). A sandboxed practice palette can teach sequences while it has focus. The full helper’s keyboard interception and Accessibility actions require a different design. See the [review guidelines](https://developer.apple.com/app-store/review/guidelines/#hardware-compatibility).
- **Direct distribution** of the current helper calls for Developer ID Application signing, the hardened runtime, Developer ID Installer signing for a package, notarization and stapling. A stable signed identity can reduce reapproval churn. Signing does not grant Accessibility, override IT policy or guarantee an administrator-free installation.
