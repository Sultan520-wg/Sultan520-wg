import {
  THREE as T,
  OrbitControls,
  STLLoader,
  mergeVertices,
} from "./three.js";
import { regions, parts } from "./atlas.js";
const loader = new STLLoader(),
  cache = new Map();
async function geometry(id) {
  if (!cache.has(id))
    cache.set(
      id,
      loader
        .loadAsync("atlas/" + id + ".stl")
        .then((g) => {
          g.deleteAttribute("normal");
          const mesh = mergeVertices(g);
          mesh.computeVertexNormals();
          return mesh;
        })
        .catch((e) => {
          cache.delete(id);
          throw e;
        }),
    );
  return cache.get(id);
}
export async function viewer(host, region, onPick, hero = false) {
  const [, , center, span, list] = regions[region],
    ids = list.split(" ");
  const meshes = await Promise.all(ids.map(geometry));
  const renderer = new T.WebGLRenderer({
    antialias: true,
    alpha: true,
    preserveDrawingBuffer: hero,
  });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 1.6));
  const canvas = renderer.domElement;
  host.replaceChildren(canvas);
  const scene = new T.Scene(),
    camera = new T.PerspectiveCamera(32, 1, 1, 4000);
  const controls = new OrbitControls(camera, canvas);
  controls.minDistance = 22;
  controls.maxDistance = 1600;
  const draw = () => renderer.render(scene, camera);
  const group = new T.Group();
  scene.add(group);
  group.rotation.x = -Math.PI / 2;
  if (region === "knee") group.rotation.z = Math.PI;
  const origin = new T.Vector3(...center);
  const objects = meshes.map((g, i) => {
    const id = ids[i],
      layer = parts[id][2];
    const mat = new T.MeshStandardMaterial({
      color: ["#eadbc3", "#e9c692", "#85becf", "#ede0bb", "#bb594e"][layer],
      side: T.DoubleSide,
      roughness: 0.55,
    });
    const mesh = new T.Mesh(g, mat);
    mesh.name = id;
    group.add(mesh);
    return mesh;
  });
  scene.add(new T.HemisphereLight(0xe4f4ff, 0x617395, 1.55));
  for (const [x, y, z, c, p] of [
    [1, 2, 2, 0xfff6e5, 2],
    [-2, 1, -1, 0x45ceff, 4],
    [1, -1, -2, 0x488eff, 3],
  ]) {
    const light = new T.DirectionalLight(c, p);
    light.position.set(x, y, z);
    scene.add(light);
  }
  function view(i = 5) {
    controls.target.copy(origin);
    camera.position
      .fromArray(
        [
          [0, 0, 1],
          [0, 0, -1],
          [-1, 0, 0],
          [1, 0, 0],
          [0, 1, 0.001],
          [0.65, 0.23, 1],
        ][i],
      )
      .normalize()
      .multiplyScalar(span * (hero ? 1.52 : 1.75))
      .add(origin);
    controls.update();
    draw();
  }
  function resize() {
    const w = host.clientWidth,
      h = host.clientHeight;
    if (!w || !h) return;
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    renderer.setSize(w, h, false);
    draw();
  }
  const observer = new ResizeObserver(resize);
  observer.observe(host);
  controls.addEventListener("change", draw);
  view();
  resize();
  let start;
  canvas.onpointerdown = (e) => (start = [e.clientX, e.clientY]);
  canvas.onpointerup = (e) => {
    if (!start || Math.hypot(e.clientX - start[0], e.clientY - start[1]) > 5)
      return;
    const box = canvas.getBoundingClientRect(),
      ray = new T.Raycaster();
    ray.setFromCamera(
      {
        x: (2 * (e.clientX - box.left)) / box.width - 1,
        y: 1 - (2 * (e.clientY - box.top)) / box.height,
      },
      camera,
    );
    const hit = ray.intersectObjects(
      objects.filter((o) => o.visible && o.material.opacity > 0.2),
    )[0];
    if (hit) onPick(hit.object.name);
  };
  if (hero) {
    controls.enabled = false;
    objects.forEach((o) => {
      o.material.color.set(parts[o.name][2] === 1 ? 0x3cdcff : 0x9dbbd2);
    });
    draw();
  }
  return {
    controls,
    camera,
    view,
    draw,
    objects,
    dispose() {
      observer.disconnect();
      controls.dispose();
      objects.forEach((o) => o.material.dispose());
      renderer.dispose();
      canvas.remove();
    },
  };
}
