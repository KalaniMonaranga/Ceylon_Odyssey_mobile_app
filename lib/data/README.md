# Data

Shared domain models and repository contracts/implementations live in this
layer. Organize repository implementations and their local or remote sources by
domain. Feature viewmodels access data through repositories, never directly
through a data source. Add persistence or network integrations only when a
feature requires them.
