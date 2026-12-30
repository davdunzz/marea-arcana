// Negli interni con la luce cotta ogni persona prende la luce del punto in cui sta: la legge game/sonde.gd dalle sonde della stanza. Fuori da li' vale l'ambiente del cielo
instance uniform vec4 amb_c : instance_index(9)=vec4(0.);     // rgb luce media, a: 1 acceso
instance uniform vec4 amb_d : instance_index(10)=vec4(0.);    // da che parte viene di piu' (nel mondo)
#define AMBIENTE if(amb_c.a>.5){vec3 nw_=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);IRRADIANCE=vec4(amb_c.rgb*max(1.+dot(nw_,amb_d.xyz),.10),1.);}
