# litorch-cad

3D OpenGL graphics, OpenCSG parametric CSG, and CGAL exact B-Rep CAD solid modeling packages for LiTorch.

Part of the [LiTorch](https://github.com/ylecun/litorch) package ecosystem.

## Install via `lipip`

```bash
# Install the entire litorch-cad bundle:
./lipip install gh:ylecun/litorch-cad

# Or install any single package (with optional --sys-deps for native C++ extensions):
./lipip install gl3d --sys-deps
```

## Included Packages (3)

- `packages/gl3d` — `./lipip install gl3d`
- `packages/opencsg` — `./lipip install opencsg`
- `packages/cgal` — `./lipip install cgal`

## Running Tests

After installing into LiTorch (`./lipip install gh:ylecun/litorch-cad`), run any test script with `litorch tests/test_<pkg>.scm`.

## License

Apache License 2.0 — see [LICENSE](LICENSE).
