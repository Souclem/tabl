#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

// La galaxie en volume : chaque point de l'écran lance un rayon à travers le
// gaz, qui brille, s'éclaire depuis son cœur et cache ce qu'il y a derrière.
// Voir lib/widgets/carte/nebuleuse.dart, qui donne toutes les valeurs.

const int NB = 10;

uniform vec2 uMilieu;
uniform vec3 uOeil;
uniform vec3 uDroite; // Par point d'écran, à une unité de profondeur.
uniform vec3 uBas;
uniform vec3 uDevant;
uniform float uAmpleur;
uniform float uTemps;
uniform float uForce;
uniform vec3 uCoeur;
uniform vec3 uBras;
uniform vec3 uBord;
uniform vec3 uLoin;
uniform vec4 uFoyer[NB]; // Centre et rayon d'une nébuleuse.
uniform vec3 uTeinte[NB];
uniform sampler2D uBruit;

out vec4 couleur;

const float COTE = 64.0;
const float CASE = 66.0;

// Un cube de bruit rangé en 8 × 8 tranches ; il se répète sans couture.
vec3 bruit(vec3 p) {
  p = fract(p) * COTE;
  float z = floor(p.z);
  float f = p.z - z;
  float z2 = z + 1.0 >= COTE ? 0.0 : z + 1.0;
  vec2 a = vec2(mod(z, 8.0), floor(z / 8.0)) * CASE + 1.0 + p.xy;
  vec2 b = vec2(mod(z2, 8.0), floor(z2 / 8.0)) * CASE + 1.0 + p.xy;
  return mix(texture(uBruit, a / (CASE * 8.0)).rgb,
             texture(uBruit, b / (CASE * 8.0)).rgb, f);
}

// Le plan de la galaxie, de travers (le même que les étoiles, en Dart).
vec3 disque(vec3 p) {
  const float ci = 0.5817, si = 0.8134, ct = 0.8525, st = -0.5227;
  float x = p.x * ct + p.y * st;
  float y = -p.x * st + p.y * ct;
  return vec3(x, y * ci + p.z * si, -y * si + p.z * ci);
}

// Le gaz des bras : x ce qui brille, y la poussière sombre.
vec2 bras(vec3 q, float r, vec3 n) {
  if (r > 1.25) return vec2(0.0);
  float a = atan(q.z, q.x);
  float tour = a - log(0.12 + r) * 2.3 - 1.1 + (n.z - 0.5) * 1.5;
  float crete = 0.5 + 0.5 * cos(2.0 * tour);
  float lane = 0.5 + 0.5 * cos(2.0 * (tour - 0.46));
  float epais = 0.085 + 0.05 * r + 0.10 * exp(-r * 7.0);
  float h = q.y / epais;
  float haut = exp(-h * h);
  float bord = smoothstep(1.22, 0.45, r);
  float plein = smoothstep(0.50, 0.98, n.x + 0.30 * crete * crete - 0.08);
  float gaz = (0.10 + crete * crete * crete) * plein * haut * bord;
  float sombre = pow(lane, 5.0) * smoothstep(0.36, 0.72, n.y) *
                 exp(-h * h * 3.0) * bord * smoothstep(0.08, 0.3, r);
  return vec2(gaz, sombre);
}

void main() {
  vec2 e = FlutterFragCoord().xy - uMilieu;
  vec3 rayon = uDevant + uDroite * e.x + uBas * e.y;
  float long_ = length(rayon);
  vec3 d = rayon / long_;

  // On ne marche que dans la boule qui contient la galaxie.
  float R = 560.0 * uAmpleur;
  float b = dot(uOeil, d);
  float c = dot(uOeil, uOeil) - R * R;
  float disc = b * b - c;
  couleur = vec4(0.0);
  if (disc <= 0.0) return;
  disc = sqrt(disc);
  float t0 = max(-b - disc, 30.0);
  float t1 = -b + disc;
  if (t1 <= t0) return;

  const int PAS = 52;
  float pas = (t1 - t0) / float(PAS);
  // Un départ différent pour chaque point : pas de tranches visibles.
  vec3 g3 = fract(vec3(FlutterFragCoord().xyx) * 0.7131);
  g3 += dot(g3, g3.yzx + 33.33);
  float grain = fract((g3.x + g3.y) * g3.z);
  float t = t0 + pas * (0.25 + 0.5 * grain);

  float echelle = 1.0 / (430.0 * uAmpleur);
  float densite = pas * echelle * 5.2;
  vec3 lumiere = vec3(0.0);
  float passe = 1.0;

  for (int i = 0; i < PAS; i++) {
    vec3 p = uOeil + d * t;
    vec3 q = disque(p) * echelle;
    float r = length(q.xz);
    vec3 pn = p * echelle;
    vec3 large = bruit(pn * 0.62 + vec3(0.0, uTemps * 0.0016, 0.0));
    vec3 fin = bruit(pn * 2.3 + (large - 0.5) * 0.42);
    vec3 n = large * 0.64 + fin * 0.46 - 0.05;

    vec2 g = bras(q, r, n);
    float pres = exp(-dot(pn, pn) * 26.0);
    // Le gaz du cœur vers les bords ; des flocons roses dans les bras.
    vec3 teinte = mix(uCoeur, uBras, smoothstep(0.08, 0.36, r));
    teinte = mix(teinte, uBord, smoothstep(0.34, 0.72, r + (n.z - 0.5) * 0.5));
    teinte = mix(teinte, uLoin, smoothstep(0.66, 1.1, r + (n.x - 0.5) * 0.4));
    vec3 eclat = teinte * g.x;
    float matiere = g.x * 0.75 + g.y * 2.6;

    // Les nébuleuses des personnes.
    for (int k = 0; k < NB; k++) {
      vec3 v = p - uFoyer[k].xyz;
      float l = dot(v, v) / (uFoyer[k].w * uFoyer[k].w + 1e-3);
      if (l >= 1.0 || uFoyer[k].w < 1.0) continue;
      float creux = 1.0 - l;
      float dedans = creux * creux *
                     smoothstep(0.56, 0.98, n.x * 0.55 + n.y * 0.5 + creux * 0.20);
      eclat += uTeinte[k] * dedans * 1.5;
      matiere += dedans * 0.9;
    }

    if (matiere > 0.003 || pres > 0.02) {
      // Le relief : le gaz tourné vers le cœur est éclairé, l'autre côté
      // reste dans son ombre.
      float vers = bruit((pn - normalize(pn + 1e-4) * 0.085) * 0.62 +
                         vec3(0.0, uTemps * 0.0016, 0.0)).x;
      float jour = clamp(0.62 + (large.x - vers) * 4.2, 0.16, 1.9);
      float proche = 0.65 + 1.7 * exp(-dot(pn, pn) * 5.0);
      // Les crêtes du gaz, plus vives.
      float fil = pow(clamp(fin.y, 0.0, 1.0), 3.0) * 2.3 + 0.42;
      vec3 emis = eclat * jour * proche * fil * 0.75 + uCoeur * pres * 0.4;
      float absorbe = exp(-matiere * densite * 2.0);
      lumiere += passe * emis * densite * smoothstep(40.0, 330.0, t);
      passe *= mix(1.0, absorbe, smoothstep(40.0, 330.0, t));
      if (passe < 0.03) break;
    }
    t += pas;
  }

  // Comme une photo : les forts éclats se tassent sans blanchir.
  vec3 f = 1.0 - exp(-lumiere * 1.15 * uForce);
  f += (grain - 0.5) / 160.0;
  float a = clamp(max(1.0 - passe, max(f.r, max(f.g, f.b))), 0.0, 1.0);
  couleur = vec4(clamp(f, 0.0, a), a);
}
