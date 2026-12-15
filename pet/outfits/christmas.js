export default {
  id: 'christmas',
  build({ THREE, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const red = matPhysical({ color: 0xcf222d, roughness: 0.79 });
    const fur = matPhysical({ color: 0xfff7eb, roughness: 0.88 });
    const leather = matPhysical({ color: 0x39231e, roughness: 0.60 });

    const tufts = new THREE.SphereGeometry(1, 12, 8);
    function addFur(parent, points, size) {
      const batch = new THREE.InstancedMesh(tufts, fur, points.length);
      const transform = new THREE.Matrix4().makeScale(...size);
      points.forEach((point, i) => batch.setMatrixAt(i, transform.setPosition(point)));
      parent.add(batch);
    }

    const outfit = new THREE.Group();
    anchors.torso.add(outfit);
    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a));
    const hem = a => 1.18 + 0.12 * (1 - Math.cos(a));
    const belt = a => 1.67 + 0.10 * (1 - Math.cos(a));
    mesh(outfit, panel(-Math.PI, Math.PI, hem, neckline, 0.19, 80, 24), red);
    mesh(outfit, panel(-Math.PI, Math.PI, a => belt(a) - 0.23, a => belt(a) + 0.23, 0.245, 80, 8), leather);
    stroke(outfit, ring(hem, 0.18), 0.16, fur, true);
    stroke(outfit, ring(neckline, 0.20), 0.26, fur, true);
    addFur(outfit, ring(neckline, 0.24, 38), [0.31, 0.25, 0.27]);
    const frontTrim = [1.30, 1.52, 1.82, 2.12, 2.34, 2.55].map(y => surfacePoint(0, y, 0.22));
    stroke(outfit, frontTrim, 0.17, fur);
    const hat = new THREE.Group();
    hat.position.set(-0.21, -0.10, -0.35);
    hat.rotation.set(-0.13, 0, -0.13);
    anchors.head.add(hat);

    // Cross sections follow the bend continuously from the wide crown through the drooping tip.
    const path = new THREE.CatmullRomCurve3([
      [0, -0.06, 0], [-0.06, 0.38, -0.03], [0.13, 0.96, -0.07],
      [0.72, 1.51, 0.02], [1.42, 1.62, 0.15], [1.96, 1.19, 0.47], [2.12, 0.69, 0.68]
    ].map(p => new THREE.Vector3(...p)));
    const profile = new THREE.SplineCurve([
      [1.88, 0], [1.73, 0.31], [1.04, 0.54], [0.57, 0.72], [0.27, 0.88], [0.12, 1]
    ].map(p => new THREE.Vector2(...p)));
    const rings = 32;
    const sides = 32;
    const vertices = [];
    const indices = [];
    const depthAxis = new THREE.Vector3(0, 0, 1);
    for (let i = 0; i <= rings; i++) {
      const t = i / rings;
      const center = path.getPoint(t);
      const tangent = path.getTangent(t);
      const across = tangent.clone().cross(depthAxis).normalize();
      const depth = across.clone().cross(tangent).normalize();
      const radius = profile.getPointAt(t).x;
      for (let j = 0; j <= sides; j++) {
        const angle = j / sides * Math.PI * 2;
        vertices.push(...center.clone().addScaledVector(across, Math.cos(angle) * radius)
          .addScaledVector(depth, Math.sin(angle) * radius * 0.74));
        if (i < rings && j < sides) {
          const a = i * (sides + 1) + j;
          const b = a + sides + 1;
          indices.push(a, b, a + 1, a + 1, b, b + 1);
        }
      }
    }
    const crown = new THREE.BufferGeometry();
    crown.setAttribute('position', new THREE.Float32BufferAttribute(vertices, 3));
    crown.setIndex(indices);
    crown.computeVertexNormals();
    const normals = crown.getAttribute('normal');
    for (let i = 0; i <= rings; i++) {
      const first = i * (sides + 1);
      const last = first + sides;
      const normal = new THREE.Vector3().fromBufferAttribute(normals, first)
        .add(new THREE.Vector3().fromBufferAttribute(normals, last)).normalize();
      normals.setXYZ(first, ...normal);
      normals.setXYZ(last, ...normal);
    }
    mesh(hat, crown, red);

    const brim = Array.from({ length: 32 }, (_, i) => {
      const a = i / 32 * Math.PI * 2;
      return new THREE.Vector3(1.84 * Math.cos(a), -0.10, 1.40 * Math.sin(a));
    });
    stroke(hat, brim, 0.26, fur, true);
    addFur(hat, brim.filter((_, i) => i % 2 === 0), [0.31, 0.28, 0.31]);
    const pom = path.getPoint(1);
    oval(hat, fur, ...pom, 0.45, 0.43, 0.43);
    const pomTufts = Array.from({ length: 6 }, (_, i) => {
      const a = i / 6 * Math.PI * 2;
      return new THREE.Vector3(pom.x + 0.28 * Math.cos(a), pom.y + 0.24 * Math.sin(a), pom.z + 0.13);
    });
    addFur(hat, pomTufts, [0.24, 0.24, 0.24]);
    return {}; // The host removes both anchor attachments and releases their mesh resources.
  }
};
