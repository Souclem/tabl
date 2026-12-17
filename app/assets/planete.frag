#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

// Une planète en vraie boule : elle tourne, la lumière du cœur de la galaxie
// l'éclaire d'un côté, et les villes de la personne brillent dans sa nuit.
// Voir lib/widgets/carte/planete.dart, qui donne toutes les valeurs.

uniform vec2 uCentre;
uniform float uRayon; // Celui du bord visible.
uniform float uDistance; // De l'œil au centre, en rayons.
uniform vec4 uTour; // sin/cos de la latitude, puis de la longitude.
uniform vec2 uCap; // sin, cos.
uniform vec3 uLumiere; // D'où elle vient (droite, haut, vers nous).
uniform float uNuit; // 1 : comme la carte de nuit, sans jour.
uniform float uJour; // Au loin, elle se perd dans la nuit.
uniform float uVu;
uniform float uTemps;
uniform vec3 uMer;
uniform vec3 uTerre;
uniform vec3 uCote;
uniform vec3 uAir;
uniform vec3 uOr;
uniform sampler2D uCarte; // r : terre, g : côtes et frontières, b : nuages.
uniform sampler2D uVilles;

out vec4 couleur;

const float PI = 3.14159265;

void main() {
  vec2 v = (FlutterFragCoord().xy - uCentre) / uRayon;
  float bord = length(v);
  vec3 L = normalize(uLumiere);
  float px = 1.2 / uRayon;

  // L'air, autour : plus vif du côté éclairé.
  float dehors = max(bord - 1.0, 0.0);
  float cote = 0.5 + 0.5 * dot(normalize(vec2(v.x, -v.y) + 1e-5), normalize(L.xy + 1e-5));
  cote = mix(0.32 + 0.9 * cote * cote, 0.55 + 0.45 * cote, uNuit);
  float halo = exp(-dehors * 15.0) * 0.55 + exp(-dehors * 5.2) * 0.16;
  halo *= cote * smoothstep(0.34, 0.2, dehors);
  vec4 fond = vec4(uAir * halo, halo * 0.55);

  if (bord > 1.0 + px) {
    couleur = fond * uVu * uJour;
    return;
  }

  // Le rayon touche la boule, vue avec la même perspective que la carte.
  vec2 w = v * min(1.0, 0.9995 / max(bord, 1e-4));
  float tanA = 1.0 / sqrt(uDistance * uDistance - 1.0);
  vec3 d = normalize(vec3(w.x * tanA, -w.y * tanA, -1.0));
  float b = -d.z * uDistance;
  float h = max(b * b - uDistance * uDistance + 1.0, 0.0);
  vec3 n = vec3(0.0, 0.0, uDistance) + d * (b - sqrt(h));

  // Vers la latitude et la longitude.
  vec3 g = vec3(n.x * uCap.y + n.y * uCap.x, n.y * uCap.y - n.x * uCap.x, n.z);
  float uy = g.y * uTour.y + g.z * uTour.x;
  float ez = g.z * uTour.y - g.y * uTour.x;
  float ux = g.x * uTour.w + ez * uTour.z;
  float uz = ez * uTour.w - g.x * uTour.z;
  vec2 uv = vec2(atan(ux, uz) / (2.0 * PI) + 0.5,
                 0.5 - asin(clamp(uy, -1.0, 1.0)) / PI);

  vec3 sol = texture(uCarte, uv).rgb;
  float nuages = texture(uCarte, vec2(fract(uv.x + uTemps * 0.0012), uv.y)).b;
  float ombre = texture(uCarte, vec2(fract(uv.x + uTemps * 0.0012 + 0.006), uv.y + 0.004)).b;
  float terre = smoothstep(0.35, 0.65, sol.r);

  float diff = dot(n, L);
  float jour = smoothstep(-0.12, 0.8, diff);
  float creux = max(n.z, 0.0);
  float rasant = pow(1.0 - creux, 3.0);

  vec3 base = mix(uMer, uTerre, terre);
  base += uCote * sol.g * mix(0.42, 0.55, uNuit) * (1.0 - 0.4 * jour);
  vec3 eclaire = mix(uMer * 2.0 + uAir * 0.05, uTerre * 1.25 + uCote * 0.04, terre);
  eclaire += uCote * sol.g * 0.25;
  // Les nuages portent leur ombre.
  float n1 = smoothstep(0.50, 0.82, nuages), n2 = smoothstep(0.50, 0.82, ombre);
  eclaire = mix(eclaire * (1.0 - 0.35 * n2), uAir * 0.4 + 0.2, n1 * 0.5);
  // Le soleil dans la mer.
  vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
  eclaire += (uAir * 0.5 + 0.5) * pow(max(dot(n, H), 0.0), 60.0) * 0.4 * (1.0 - terre) * (1.0 - n1);

  vec3 c = mix(base * 0.9, eclaire, jour * (1.0 - uNuit));
  // Le soleil couchant, à la limite du jour.
  float soir = exp(-pow((diff - 0.05) * 5.5, 2.0)) * (1.0 - uNuit);
  c += uAir * soir * 0.16;

  // Les villes, dans la nuit ; un peu encore le jour.
  float villes = texture(uVilles, uv).r;
  float allume = mix(1.0 - 0.55 * jour, 1.0, uNuit);
  c += uOr * villes * allume * 1.15 + vec3(1.0) * pow(villes, 4.0) * allume * 0.8;

  // L'atmosphère.
  c += uAir * rasant * (0.12 + 0.85 * mix(jour, 0.55 * cote, uNuit));
  c = mix(c, c * (0.55 + 0.45 * creux), uNuit);
  c = 1.0 - exp(-c * 1.5);

  float plein = smoothstep(1.0 + px, 1.0 - px, bord);
  vec4 boule = vec4(c, 1.0);
  couleur = mix(fond, boule, plein);
  couleur.rgb *= uJour;
  couleur *= uVu;
}
