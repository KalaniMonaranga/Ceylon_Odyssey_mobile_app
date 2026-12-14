# Features

Keep product functionality in feature-first modules. A feature owns its screens,
presentation state, and feature-only widgets. Reusable UI and shared data
contracts remain outside feature folders.

Use this structure as a feature grows:

```text
features/<feature>/
  models/       # Feature-facing view data when it is not a domain model
  viewmodels/   # Riverpod Notifiers and presentation state
  views/        # Screens and route-level UI
  widgets/      # Components used only by this feature
```

Views render state and forward user actions to viewmodels. Viewmodels coordinate
repositories and expose immutable presentation state. Keep networking and
persistence out of views. Small features may omit unused folders rather than
creating empty placeholder files.
