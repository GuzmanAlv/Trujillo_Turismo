'use strict';
const MODES = new Set(['WALK', 'TRANSIT']);
function validateRoute(body) {
  if (!body || !MODES.has(body.travelMode)) throw new Error('Medio de transporte inválido');
  for (const key of ['origin', 'destination']) {
    const p = body[key];
    if (!p || !Number.isFinite(p.latitude) || !Number.isFinite(p.longitude) ||
        Math.abs(p.latitude) > 90 || Math.abs(p.longitude) > 180) throw new Error('Coordenadas inválidas');
    // Service area: Trujillo and its surrounding districts. Bounds limit abuse.
    if (p.latitude < -8.5 || p.latitude > -7.5 || p.longitude < -79.6 || p.longitude > -78.5) throw new Error('Fuera del área de cobertura');
  }
  const waypoint = p => ({location:{latLng:{latitude:p.latitude, longitude:p.longitude}}});
  return {origin:waypoint(body.origin), destination:waypoint(body.destination), travelMode:body.travelMode, languageCode:'es-PE', units:'METRIC'};
}
module.exports = {validateRoute};
