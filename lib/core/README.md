# Core

App-wide theme, design tokens, routing, utilities, and error types. Keep this
layer independent of individual features. Feature screens register routes in
the router but should not own the app-wide navigation shell.

## Visual palette

These are the app's selected interface tokens, guided by the existing Ceylon
Odyssey theme and destination photography. They are design choices for the
application and are not presented as official company color specifications.

| Token | Hex | Use |
| --- | --- | --- |
| Deep navy | `#102A43` | Light-mode primary and headings |
| Ocean blue | `#1677A8` | Accent actions and selected states |
| Light ocean blue | `#8CD3F0` | Dark-mode accents |
| White | `#FFFFFF` | Elevated light surfaces |
| Subtle ivory | `#F7F3EA` | Secondary light surface |
| Light canvas | `#F6F9FB` | Light-mode page background |
| Dark navy | `#081522` | Dark-mode page background |
| Blue-grey | `#142A3D` | Dark-mode surfaces |
