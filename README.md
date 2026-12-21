# tigr_tensor

## Package install

```sh
daomai install tigr_tensor-0.1.0
```

Use DaoMai 0.2.36 for the verified source and native x64 smoke checks. Set
DAOMAI_GITHUB_AUTH to a GitHub Authorization header for the private packages.

Typed host tensors for the TANN contract v1 (`TigrAI/contracts/v1/tensor-backend.md`):
`BufferDesc` and `TensorDesc` with the contract field names, the closed dtype registry,
checked shapes, strides, spans and overflow, read-only and read-write views, explicit
`close()` lifecycle with scoped arenas, and deterministic scalar CPU reference kernels.
No type in this package or its imports defines a finalizer.

Import name: `tensor`.

Point DaoMai to the checkout with `daomai run --path <checkout> main.tg`
from a consumer project. The tensor package has no external dependencies.

## Example

```tigr
from tensor import TensorDesc, Arena, from_list_f, add, dot, transpose_view, get_f


def main() -> None:
    job: Arena = Arena("job.1")
    a: TensorDesc = job.tensor("f32", [2, 3])
    b: TensorDesc = job.tensor("f32", [2, 3])
    from_list_f(a, [1.0, 2.0, 3.0, 4.0, 5.0, 6.0])
    from_list_f(b, [1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
    add(a, b, b)
    t: TensorDesc = transpose_view(b, [1, 0])
    job.adopt_tensor(t)
    print(dot(a, b), get_f(t, [2, 1]))    # 112.0 7.0
    job.close()          # closes t, b, a (reverse creation order) and frees their buffers


main()
```

## Local checks

Run `daomai run --strict --no-cache --path . tests/test_tensor.tg` from the
module checkout. On Windows, `powershell -NoProfile -File tests/run_tests.ps1`
also builds and runs the native and allocation checks and builds Android
ARM64 and ARMv7 test binaries. If DaoMai needs an explicit runtime location,
pass `-RuntimeRoot <compiler>` to the script or add `--path <compiler>` to
individual commands, where `<compiler>` contains the matching `rt/` directory.

For Linux x64, build with
`daomai build tests/test_tensor.tg --path . --strict --no-cache --target linux-x64 -o work/test-tensor-linux`
and run `work/test-tensor-linux` on that host.

## Rules

- dtypes: `f32`, `f64` (ACTIVE); `i32`, `i64`, `u8` (ACTIVE-UNVERIFIED in contract 1.0.0);
  `f16`, `bf16`, `q8_0`, `q4_0`, `q4_k` raise `UNSUPPORTED`/`dtype.<name>_unverified`.
- Errors raise `TensorError` with the contract `Error` fields (`code`, `category`,
  `detail`, `retryable_hint`, `safe_message`).
- Descriptors are snapshots; live state is held in a module registry. Every operation
  checks it, so a closed tensor or buffer raises `RESOURCE_CLOSED` and freed memory is
  never touched.
- `tensor_snapshot(tensor)` returns a fresh descriptor for the same open tensor.
  Both descriptors share one lifetime. Closing either invalidates both. Use `view`
  to create a separate registry entry or `clone` to copy tensor contents.
- Kernels are scalar loops in row-major index order. Reductions accumulate in f64.

Module map: [tensor/MODULE_MAP.md](tensor/MODULE_MAP.md). Licence: [MIT](tensor/LICENSE-MIT)
or [Apache-2.0](tensor/LICENSE-APACHE), at your option.
