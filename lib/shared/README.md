# Shared UI

Reusable presentation components used by more than one feature belong here.

```text
shared/
  navigation/  # App-wide navigation shell and destination controls
  widgets/     # Buttons, cards, and loading/empty/error state views
```

Keep product-specific content in its feature. Shared widgets should receive
content and callbacks through constructor parameters and read visual styling
from the active Material theme.
