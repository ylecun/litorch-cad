# litorch-cad

3D OpenGL graphics, OpenCSG parametric CSG, and CGAL exact B-Rep CAD solid modeling packages for LiTorch.

Part of the [LiTorch](https://github.com/ylecun/litorch) package ecosystem.

## Install via `lipip`

```bash
# Install the entire litorch-cad bundle (with native C++/Qt/CGAL system dependencies):
./lipip install gh:ylecun/litorch-cad --sys-deps

# Or install any single package:
./lipip install gl3d --sys-deps
./lipip install opencsg --sys-deps
./lipip install cgal --sys-deps
```

## Included Packages (3)

| Package | Description | Install |
| :--- | :--- | :--- |
| [`gl3d`](packages/gl3d/README.md) | Hardware-accelerated Qt 6 + OpenGL 3.3 Core 3D scene viewer (`Scene3D`), shaded primitives, and PyTorch tensor heightfield surfaces | `./lipip install gl3d --sys-deps` |
| [`opencsg`](packages/opencsg/README.md) | OpenCSG 1.8.2 interactive parametric 3D solid modeling, live Qt 6 CSG viewport, PyTorch ray-casting, and STL export | `./lipip install opencsg --sys-deps` |
| [`cgal`](packages/cgal/README.md) | CGAL 6.x exact B-Rep solid modeling: exact booleans, 3D Minkowski sum, convex hull, AABB-tree SDF, mass/inertia tensors, STL/OBJ/PLY I/O | `./lipip install cgal --sys-deps` |

## Running Tests

After installing into LiTorch (`./lipip install gh:ylecun/litorch-cad --sys-deps`), run any test script with:

```bash
./litorch tests/test_<pkg>.scm
```

## License

Apache License 2.0 — see [LICENSE](LICENSE).
