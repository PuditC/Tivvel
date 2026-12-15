export default {
  id: 'loykrathong',
  build({ THREE, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const { torso, head } = anchors;
    const ivory = matPhysical({ color: 0xffe8ac, roughness: 0.81 });
    const silk = matPhysical({ color: 0xeebb53, roughness: 0.72, sheen: 0.22 });
    const trim = matPhysical({ color: 0xffd16b, roughness: 0.62 });
    const green = matPhysical({ color: 0x347b43, roughness: 0.83 });
    const pink = matPhysical({ color: 0xf48a9c, roughness: 0.78 });

    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a));
    const hem = a => 1.18 + 0.12 * (1 - Math.cos(a));
    mesh(torso, panel(-Math.PI, Math.PI, hem, neckline, 0.31, 80, 20), silk);
    stroke(torso, ring(hem, 0.33), 0.13, trim, true);
    stroke(torso, ring(neckline, 0.34), 0.21, trim, true);

    const sashEdge = a => neckline(a) - 0.76 + 0.34 * Math.sin(a - 0.21);
    const sashTop = a => Math.min(neckline(a) - 0.09, sashEdge(a) + 0.44);
    mesh(torso, panel(-Math.PI, Math.PI, sashEdge, sashTop, 0.39, 96, 12), ivory);
    for (const edge of [sashEdge, sashTop]) {
      stroke(torso, ring(edge, 0.41, 96), 0.075, trim, true);
    }
    for (const a of [-0.56, -0.28, 0.28, 0.56]) {
      const y = hem(a) + 0.25;
      const diamond = [[a, y + 0.16], [a + 0.065, y], [a, y - 0.16], [a - 0.065, y]];
      stroke(torso, diamond.map(([angle, height]) => surfacePoint(angle, height, 0.36)),
        0.045, ivory, true);
    }

    const petalGeo = new THREE.SphereGeometry(1, 12, 8);
    const transform = new THREE.Object3D();
    function flower(parent, material, count, placePetal) {
      const petals = new THREE.InstancedMesh(petalGeo, material, count);
      for (let i = 0; i < count; i++) {
        placePetal(i * 2 * Math.PI / count);
        transform.updateMatrix();
        petals.setMatrixAt(i, transform.matrix);
      }
      parent.add(petals);
    }

    function blossom(parent, x, y, z, size) {
      flower(parent, trim, 5, a => {
        transform.position.set(x + Math.cos(a) * size * 0.53, y + Math.sin(a) * size * 0.53, z);
        transform.rotation.set(0, 0, a);
        transform.scale.set(size * 0.42, size * 0.31, size * 0.29);
      });
      oval(parent, ivory, x, y, z + size * 0.20, size * 0.30, size * 0.30, size * 0.21);
    }

    const ornament = new THREE.Group();
    ornament.position.set(0.20, 0.37, -0.45);
    head.add(ornament);
    blossom(ornament, -1.45, 0.10, 0.30, 0.73);
    blossom(ornament, -0.53, 0.50, 0.57, 0.92);
    blossom(ornament, 0.64, 0.88, 0.62, 1.16);
    blossom(ornament, 1.71, 0.45, 0.29, 0.78);
    blossom(ornament, 1.73, -0.12, 0.57, 0.36);

    const clasp = new THREE.Group();
    clasp.position.copy(surfacePoint(0.65, sashTop(0.65) - 0.16, 0.46));
    clasp.rotation.y = 0.40;
    torso.add(clasp);
    blossom(clasp, 0, 0, 0, 0.36);

    const krathong = new THREE.Group();
    krathong.position.set(-0.67, 0.11, 0.30);
    krathong.scale.set(1.35, 1.24, 1.20);
    anchors.leftHand.add(krathong);
    oval(krathong, green, 0, -0.20, 0, 0.91, 0.26, 0.70);
    function lotusLayer(material, count, radius, y, height, tilt) {
      flower(krathong, material, count, a => {
        transform.position.set(Math.sin(a) * radius, y, Math.cos(a) * radius * 0.81);
        transform.rotation.set(0, a, 0);
        transform.rotateX(tilt);
        transform.scale.set(0.25, height, 0.14);
      });
    }
    lotusLayer(green, 9, 0.69, 0.02, 0.39, 0.59);
    lotusLayer(pink, 8, 0.49, 0.13, 0.36, 0.39);
    mesh(krathong, new THREE.CylinderGeometry(0.115, 0.12, 0.57, 12), ivory, -0.13, 0.36);
    mesh(krathong, new THREE.CylinderGeometry(0.045, 0.049, 0.84, 8),
      matPhysical({ color: 0x8f553a }), 0.25, 0.44, -0.16).rotation.z = -0.12;
    const flame = oval(krathong, matPhysical({
      color: 0xffbd46, emissive: 0xff780b, emissiveIntensity: 0.8
    }), -0.13, 0.77, 0, 0.126, 0.20, 0.11);
    return {
      update(t) {
        flame.scale.y = 0.20 + 0.019 * Math.sin(t * 10) + 0.008 * Math.sin(t * 17);
        flame.rotation.z = 0.12 * Math.sin(t * 8);
      }
    };
  }
};
