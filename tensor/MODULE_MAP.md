# tigr_tensor module map

| Source | Responsibility |
| --- | --- |
| `__init__.tg` | Public entry point |
| `_errors.tg` | `TensorError` (contract `Error` fields) and code-to-category map |
| `_dtype.tg` | Closed dtype registry, element sizes, RESERVED/unknown rejection |
| `_buffer.tg` | Buffer registry, `BufferDesc`, alignment, ownership transfer, explicit close, request-scoped zeroing, view_rw interval claims, checked size arithmetic |
| `_tensor.tg` | Tensor registry, `TensorDesc`, checked `tensor_snapshot`, validation rules 1-6, views (`view`, `slice_view`, `transpose_view`), scalar element access |
| `_kernels.tg` | Scalar CPU kernels: `add`, `mul`, `sum_f`, `dot`, `fill_f`, `copy_tensor`, `clone`, list conversion |
| `_arena.tg` | Scoped `Arena`: reverse-order close of registered children |
| `../tests/` | `test_tensor.tg` (conformance), `leak_driver.tg` (leak gate), `run_tests.ps1` |

The module is an original Tigr implementation of `TigrAI/contracts/v1/tensor-backend.md`.
It uses DaoMai's built-in `mem` API. No third-party source is bundled.
