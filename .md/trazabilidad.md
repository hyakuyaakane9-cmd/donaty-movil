<!DOCTYPE html>

<html lang="es"><head><meta charset="utf-8"/><meta content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover" name="viewport"/><meta content="mobile_stack" name="shell-type"/><link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,100..700,0..1,-50..200" rel="stylesheet"/><link href="https://fonts.googleapis.com" rel="preconnect"/><link crossorigin="" href="https://fonts.gstatic.com" rel="preconnect"/><link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;family=Outfit:wght@600;700&amp;display=swap" rel="stylesheet"/>
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&amp;display=swap" rel="stylesheet"/><script src="https://cdn.tailwindcss.com"></script><script id="tailwind-config">tailwind.config = { darkMode: "class", theme: { extend: { colors: { "on-primary-container": "#778db2", "on-secondary-fixed-variant": "#6e3900", "surface-bright": "#f9f9ff", "on-surface-variant": "#44474e", "on-tertiary": "#ffffff", "inverse-surface": "#263143", "surface-container": "#e7eeff", "tertiary": "#00130a", "secondary-fixed": "#ffdcc3", "tertiary-container": "#002b1b", "on-primary-fixed": "#001c3b", "surface-tint": "#495f82", "primary-fixed": "#d5e3ff", "error-container": "#ffdad6", "on-error-container": "#93000a", "primary": "#001026", "on-tertiary-fixed-variant": "#005236", "on-surface": "#111c2d", "primary-container": "#0b2545", "on-secondary-container": "#663500", "surface-container-lowest": "#ffffff", "on-secondary-fixed": "#2f1500", "tertiary-fixed-dim": "#4edea3", "secondary-fixed-dim": "#ffb77d", "outline-variant": "#c4c6cf", "surface-container-high": "#dee8ff", "surface-dim": "#cfdaf2", "tertiary-fixed": "#6ffbbe", "surface": "#f9f9ff", "inverse-on-surface": "#ecf1ff", "on-tertiary-container": "#009f6e", "on-tertiary-fixed": "#002113", "on-secondary": "#ffffff", "inverse-primary": "#b1c7f0", "surface-variant": "#d8e3fb", "surface-container-highest": "#d8e3fb", "background": "#f9f9ff", "outline": "#74777f", "secondary": "#904d00", "on-error": "#ffffff", "secondary-container": "#fe932c", "error": "#ba1a1a", "on-primary-fixed-variant": "#314769", "on-primary": "#ffffff", "on-background": "#111c2d", "primary-fixed-dim": "#b1c7f0", "surface-container-low": "#f0f3ff" }, borderRadius: { "DEFAULT": "0.25rem", "lg": "0.5rem", "xl": "0.75rem", "full": "9999px" }, spacing: { "space-lg": "1.5rem", "gutter": "1rem", "margin": "1rem", "margin-tablet": "2rem", "gutter-tablet": "1.5rem", "space-md": "1rem", "space-xs": "0.25rem", "space-sm": "0.5rem", "space-xl": "2rem" }, fontFamily: { "code-sm": ["Inter"], "headline-md": ["Outfit"], "label-sm": ["Inter"], "headline-lg": ["Outfit"], "display-lg": ["Outfit"], "label-md": ["Inter"], "label-lg": ["Inter"], "body-md": ["Inter"], "headline-sm": ["Outfit"], "body-sm": ["Inter"], "headline-lg-mobile": ["Outfit"], "body-lg": ["Inter"] }, fontSize: { "code-sm": ["12px", { "lineHeight": "16px", "letterSpacing": "0.05em", "fontWeight": "500" }], "headline-md": ["22px", { "lineHeight": "28px", "letterSpacing": "-0.01em", "fontWeight": "600" }], "label-sm": ["11px", { "lineHeight": "14px", "letterSpacing": "0.04em", "fontWeight": "700" }], "headline-lg": ["30px", { "lineHeight": "38px", "letterSpacing": "-0.015em", "fontWeight": "700" }], "display-lg": ["36px", { "lineHeight": "44px", "letterSpacing": "-0.02em", "fontWeight": "700" }], "label-md": ["12px", { "lineHeight": "16px", "letterSpacing": "0.02em", "fontWeight": "600" }], "label-lg": ["14px", { "lineHeight": "20px", "letterSpacing": "0.01em", "fontWeight": "600" }], "body-md": ["14px", { "lineHeight": "20px", "fontWeight": "400" }], "headline-sm": ["18px", { "lineHeight": "24px", "fontWeight": "600" }], "body-sm": ["12px", { "lineHeight": "16px", "fontWeight": "400" }], "headline-lg-mobile": ["26px", { "lineHeight": "32px", "letterSpacing": "-0.01em", "fontWeight": "700" }], "body-lg": ["16px", { "lineHeight": "24px", "fontWeight": "400" }] } } } }</script><style>@layer base{html,body{width:100vw;margin:0;padding:0;}body{overscroll-behavior:none;}.pb-safe{padding-bottom:env(safe-area-inset-bottom,0px);}.pt-safe{padding-top:env(safe-area-inset-top,0px);}main>:first-child{margin-top:0!important;}main>:last-child{margin-bottom:0!important;}}::-webkit-scrollbar{display:none;}</style><style>
    body {
      min-height: max(884px, 100dvh);
    }
  </style>
  </head><body class="bg-surface font-body-md text-body-md text-on-surface antialiased flex flex-col min-h-screen"><header class="fixed top-0 inset-x-0 z-50 bg-surface-container-lowest/85 backdrop-blur-xl shadow-[0_1px_8px_rgba(11,37,69,0.05)] pt-safe"><div class="h-16 px-gutter flex items-center justify-between"><div class="flex items-center gap-space-xs"><button aria-label="Regresar" class="w-11 h-11 flex items-center justify-center text-primary-container hover:bg-surface-container/60 rounded-full transition-colors active:scale-95" onclick="history.back()"><span class="material-symbols-outlined text-[24px]">arrow_back</span></button><div class="flex flex-col ml-1"><span class="font-label-sm text-label-sm uppercase tracking-wider text-secondary">Donaty EPN</span><h1 class="font-headline-sm text-headline-sm text-on-surface leading-tight tracking-tight">Historial De Mi Donación</h1></div></div><div class="flex items-center gap-space-xs"><button aria-label="Ayuda e Información sobre la Donación" class="w-11 h-11 flex items-center justify-center text-on-surface-variant hover:text-primary transition-colors"><span class="material-symbols-outlined text-[22px]">help_outline</span></button><div class="w-8 h-8 rounded-full bg-primary flex items-center justify-center"><span class="material-symbols-outlined text-on-primary text-[18px]">person</span></div></div></div></header><main class="flex flex-col flex-1 relative w-full pt-16 pb-safe bg-surface"><div class="flex flex-col w-full pb-8">
<!-- Privacy & HU-017 Ownership Advisory Banner -->
<div class="px-gutter pt-3 pb-1">
<div class="bg-surface-container-low rounded-xl p-3 flex items-start gap-3 shadow-sm">
<div class="w-8 h-8 rounded-full bg-primary-container text-on-primary flex items-center justify-center shrink-0">
<span class="material-symbols-outlined text-[18px]">verified_user</span>
</div>
<div class="flex flex-col min-w-0">
<span class="font-label-sm text-label-sm uppercase tracking-wider text-secondary font-semibold">Seguridad &amp; Trazabilidad EPN</span>
<p class="font-body-sm text-body-sm text-on-surface-variant leading-snug">
          Vista exclusiva de donante: Solo tienes acceso a auditar tus donaciones registradas.
        </p>
</div>
</div>
</div>
<!-- Expediente Hero / Overview Card -->
<div class="px-gutter mt-3">
<div class="bg-surface-container-lowest rounded-xl p-4 shadow-sm flex flex-col gap-3">
<!-- Status Badge & Dossier ID -->
<div class="flex items-center justify-between gap-2">
<div class="flex items-center gap-1.5 bg-surface-container px-2.5 py-1 rounded-full">
<span class="material-symbols-outlined text-[16px] text-primary-container">folder_open</span>
<span class="font-code-sm text-code-sm text-primary-container font-semibold tracking-wide">#DON-EPN-2024-104</span>
</div>
<div class="flex items-center gap-1.5 bg-tertiary-container text-on-tertiary-container px-3 py-1 rounded-full shadow-[0_0_12px_rgba(0,159,110,0.18)]">
<span class="w-2 h-2 rounded-full bg-tertiary-fixed animate-pulse"></span>
<span class="font-label-sm text-label-sm uppercase tracking-wide">ENTREGADA</span>
</div>
</div>
<!-- Donante Profile Line -->
<div class="flex items-center justify-between pt-1">
<div class="flex items-center gap-2.5 min-w-0">
<div class="w-10 h-10 rounded-full bg-surface-container-high text-primary-container flex items-center justify-center shrink-0 font-headline-sm text-headline-sm">
            M
          </div>
<div class="flex flex-col min-w-0">
<div class="flex items-center gap-1.5">
<span class="font-headline-sm text-headline-sm text-on-surface truncate">María Elena Morales (Tú)</span>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant truncate">Asoc. Estudiantil Sistemas EPN</span>
</div>
</div>
<div class="bg-tertiary-container/20 text-on-tertiary-container px-2 py-0.5 rounded-full flex items-center gap-1 shrink-0">
<span class="material-symbols-outlined text-[14px] text-on-tertiary-container">verified</span>
<span class="font-label-sm text-label-sm">Donante Verificado</span>
</div>
</div>
<!-- Campaign & Goods Grid -->
<div class="grid grid-cols-1 gap-2.5 pt-2">
<div class="bg-surface-container-low rounded-lg p-3 flex flex-col gap-1">
<span class="font-label-sm text-label-sm uppercase tracking-wider text-on-surface-variant flex items-center gap-1">
<span class="material-symbols-outlined text-[14px] text-secondary">campaign</span>
            Campaña Vinculada
          </span>
<span class="font-body-md text-body-md font-semibold text-primary-container">
            Campaña Útiles Escolares Politécnicos 2024
          </span>
</div>
<div class="bg-surface-container-low rounded-lg p-3 flex flex-col gap-1">
<span class="font-label-sm text-label-sm uppercase tracking-wider text-on-surface-variant flex items-center gap-1">
<span class="material-symbols-outlined text-[14px] text-secondary">inventory_2</span>
            Bienes Donados
          </span>
<span class="font-body-md text-body-md text-on-surface font-medium">
            15 Cuadernos Universitarios y 5 Paquetes de Útiles
          </span>
</div>
</div>
</div>
</div>
<!-- Requisito HU-017: Tarjeta Oficial de Cierre de Entrega (Estado "Entregada") -->
<div class="px-gutter mt-4">
<div class="bg-surface-container-lowest rounded-xl p-4 shadow-md overflow-hidden relative">
<div class="flex items-center justify-between pb-3">
<div class="flex items-center gap-2">
<div class="w-7 h-7 rounded-full bg-tertiary-container text-on-tertiary-container flex items-center justify-center">
<span class="material-symbols-outlined text-[16px]">task_alt</span>
</div>
<span class="font-headline-sm text-headline-sm text-primary-container">Acta de Cierre Definitivo</span>
</div>
<span class="bg-primary-fixed text-on-primary-fixed font-code-sm text-code-sm px-2.5 py-0.5 rounded-md">
          Folio #ACT-2024-889
        </span>
</div>
<div class="space-y-3 pt-1">
<!-- Beneficiario Final -->
<div class="flex items-start gap-2.5">
<span class="material-symbols-outlined text-secondary text-[20px] shrink-0 mt-0.5">location_city</span>
<div class="flex flex-col min-w-0">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase">Beneficiario Final Receptor</span>
<span class="font-body-md text-body-md font-semibold text-on-surface">Fundación Niños Andinos EPN / Casa Hogar San Francisco</span>
</div>
</div>
<!-- Fecha y hora del cierre -->
<div class="flex items-start gap-2.5">
<span class="material-symbols-outlined text-secondary text-[20px] shrink-0 mt-0.5">schedule</span>
<div class="flex flex-col min-w-0">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase">Fecha y Hora de Cierre</span>
<span class="font-body-md text-body-md text-on-surface">28 de Octubre de 2024 • 15:45 GMT-5</span>
</div>
</div>
<!-- Custodia & Firmantes -->
<div class="flex items-start gap-2.5">
<span class="material-symbols-outlined text-secondary text-[20px] shrink-0 mt-0.5">badge</span>
<div class="flex flex-col min-w-0">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase">Responsables Institucionales</span>
<p class="font-body-sm text-body-sm text-on-surface">
<strong class="font-semibold text-on-surface">Lic. Martha Guayasamín</strong> (Receptora Autorizada)<br/>
<strong class="font-semibold text-on-surface">Juan Pablo Pérez</strong> (#REC-4412 Recolector EPN)
            </p>
</div>
</div>
</div>
<!-- Action Voucher CTA -->
<button class="mt-4 w-full bg-primary-container text-on-primary py-3 px-4 rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 active:scale-95 transition-transform shadow-sm" id="btn-comprobante">
<span class="material-symbols-outlined text-[18px]">verified</span>
<span>Ver Comprobante de Entrega Digital</span>
</button>
</div>
</div>
<!-- Timeline Section Header -->
<div class="px-gutter mt-6 flex items-center justify-between">
<div class="flex items-center gap-2">
<span class="material-symbols-outlined text-primary-container text-[20px]">timeline</span>
<h2 class="font-headline-sm text-headline-sm text-on-surface">Línea de Tiempo Auditada</h2>
</div>
<span class="font-label-sm text-label-sm text-on-surface-variant bg-surface-container px-2 py-0.5 rounded-full">4 Etapas</span>
</div>
<!-- Interactive Chronological Timeline (4 Stages) -->
<div class="px-gutter mt-3 flex flex-col">
<!-- ETAPA 4: Conclusión (Donación Entregada) -->
<div class="relative pl-7 pb-6">
<!-- Vertical connecting line -->
<div class="absolute left-3 top-3 bottom-0 w-0.5 bg-primary-container"></div>
<!-- Milestone Dot -->
<div class="absolute left-1 top-1.5 w-4 h-4 rounded-full bg-tertiary-container flex items-center justify-center ring-4 ring-tertiary-fixed-dim/40 shadow-sm">
<span class="material-symbols-outlined text-[10px] text-tertiary-fixed font-bold">check</span>
</div>
<!-- Card Container -->
<div class="bg-surface-container-lowest rounded-xl p-3.5 shadow-sm flex flex-col gap-2.5">
<div class="flex items-start justify-between gap-2">
<div>
<span class="font-label-sm text-label-sm uppercase font-semibold text-tertiary-fixed-dim bg-tertiary-container px-2 py-0.5 rounded-full">Etapa 4 • Conclusión</span>
<h3 class="font-headline-sm text-headline-sm text-on-surface mt-1 leading-snug">Donación Entregada y Cierre Definitivo</h3>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant shrink-0 text-right">28 Oct • 15:45</span>
</div>
<div class="flex items-center gap-1.5 text-on-surface-variant">
<span class="material-symbols-outlined text-[16px] text-secondary">how_to_reg</span>
<span class="font-body-sm text-body-sm">
<strong class="font-semibold text-on-surface">Lic. Martha Guayasamín</strong> (Receptora) &amp; <strong class="font-semibold text-on-surface">Juan Pablo Pérez</strong> (Recolector EPN)
          </span>
</div>
<!-- Requisito HU-017: 2 Fotografías de evidencia con geo-sellado -->
<div class="mt-1 flex flex-col gap-2">
<div class="flex items-center justify-between">
<span class="font-label-sm text-label-sm uppercase tracking-wide text-on-surface-variant flex items-center gap-1">
<span class="material-symbols-outlined text-[14px] text-on-tertiary-container">photo_camera</span>
              Evidencias Fotográficas de Entrega (2)
            </span>
<span class="font-code-sm text-code-sm text-on-tertiary-container flex items-center gap-0.5">
<span class="material-symbols-outlined text-[13px]">location_on</span> Geo-Sellado EPN
            </span>
</div>
<div class="grid grid-cols-2 gap-2">
<!-- Photo 1 -->
<div class="relative rounded-lg overflow-hidden bg-surface-container aspect-[4/3] group cursor-pointer" onclick="toggleZoom(this)">
<img class="w-full h-full object-cover" data-alt="Fotografía institucional formal de entrega de cajas de útiles escolares y cuadernos politécnicos en la Casa Hogar San Francisco, con sello de auditoría de la Escuela Politécnica Nacional, iluminación natural nítida y profesional." src="https://lh3.googleusercontent.com/aida-public/AB6AXuDBSamlaA4UCzgbSKp0osBBrJTo-yZRsSk080eGvPIyS5Whd8gZuIrIE8K1hard1jvadM6C0UGsfJXIx1YkhyrIChB4_2jOuOhiTsBkzZ7zorE5NR60WsxxDZmAvHNVR6rGElPF-pL2kfd7oNA8O223P7x5TwVmOYtLd1YIcoy7oTS8m5_EgBTPbnm8kEwPIsaogrv2wHdhZL78mKVK8kRlUp2paPCrYoxxHDH7t0EgrZnkreR22Ue8mw"/>
<div class="absolute inset-x-0 bottom-0 bg-gradient-to-t from-primary/90 to-transparent p-1.5 flex flex-col">
<span class="font-code-sm text-code-sm text-on-primary font-medium text-[10px] leading-tight">Recepción en Sede</span>
<span class="font-code-sm text-code-sm text-on-primary-fixed-variant text-[9px]">Lat -0.2104, Lon -78.4891</span>
</div>
</div>
<!-- Photo 2 -->
<div class="relative rounded-lg overflow-hidden bg-surface-container aspect-[4/3] group cursor-pointer" onclick="toggleZoom(this)">
<img class="w-full h-full object-cover" data-alt="Fotografía de la firma y entrega formal de paquetes de cuadernos universitarios sellados a directivos de la Fundación Niños Andinos con verificación y credenciales visibles de la EPN." src="https://lh3.googleusercontent.com/aida-public/AB6AXuAPdAs7Xs0T5lAdWJ4-gmVvZaR3sTlMO1JpG-NxfLD_qEIOupKQiu2AeZ5OSLuQz7WozdrAJgxulWVcce98i1EAyzNUjPAN94LnWxjeNtjjp5188QgrxnGB-oJdy-zALDmLupnHDXWdkqS5-KdYHvJsmBG8_m20tWtIIztZu9iadTnOA189JnVLPccLXiB1B3xBDxdk6EOXuS6qxpjHc0T8j8QFVhWpZahumbH2CVDbBWNEz5L_z4jnRw"/>
<div class="absolute inset-x-0 bottom-0 bg-gradient-to-t from-primary/90 to-transparent p-1.5 flex flex-col">
<span class="font-code-sm text-code-sm text-on-primary font-medium text-[10px] leading-tight">Acta y Verificación</span>
<span class="font-code-sm text-code-sm text-on-primary-fixed-variant text-[9px]">Sello EPN-AUDIT-2810</span>
</div>
</div>
</div>
</div>
</div>
</div>
<!-- ETAPA 3: Logística (En Traslado / Transporte) -->
<div class="relative pl-7 pb-6">
<!-- Vertical connecting line -->
<div class="absolute left-3 top-3 bottom-0 w-0.5 bg-primary-container"></div>
<!-- Milestone Dot -->
<div class="absolute left-1 top-1.5 w-4 h-4 rounded-full bg-primary-container flex items-center justify-center ring-4 ring-primary-fixed/40">
<span class="material-symbols-outlined text-[10px] text-on-primary font-bold">local_shipping</span>
</div>
<!-- Card Container -->
<div class="bg-surface-container-lowest rounded-xl p-3.5 shadow-sm flex flex-col gap-2.5">
<div class="flex items-start justify-between gap-2">
<div>
<span class="font-label-sm text-label-sm uppercase font-semibold text-secondary bg-secondary-fixed/40 px-2 py-0.5 rounded-full">Etapa 3 • Logística</span>
<h3 class="font-headline-sm text-headline-sm text-on-surface mt-1 leading-snug">En Traslado / Transporte Institucional</h3>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant shrink-0 text-right">28 Oct • 11:20</span>
</div>
<div class="flex items-center gap-1.5 text-on-surface-variant">
<span class="material-symbols-outlined text-[16px] text-secondary">person_pin</span>
<span class="font-body-sm text-body-sm">
            Responsable: <strong class="font-semibold text-on-surface">Juan Pablo Pérez</strong> (Recolector Institucional EPN)
          </span>
</div>
<div class="bg-surface-container-low rounded-lg p-2.5 flex items-center gap-2">
<span class="material-symbols-outlined text-[18px] text-primary-container">route</span>
<div class="flex flex-col min-w-0">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase">Ruta Oficial Autorizada</span>
<span class="font-body-sm text-body-sm text-primary-container font-medium truncate">Campus EPN Ladrón de Guevara → Casa Hogar San Francisco</span>
</div>
</div>
<!-- Requisito HU-017: Mensaje informativo sin fotos -->
<div class="bg-surface-container rounded-lg p-2.5 flex items-center gap-2.5">
<span class="material-symbols-outlined text-on-surface-variant text-[18px] shrink-0">no_photography</span>
<p class="font-body-sm text-body-sm text-on-surface-variant italic">
            Sin fotografías registradas en esta etapa logística de transporte.
          </p>
</div>
</div>
</div>
<!-- ETAPA 2: Acopio (Recolección Física Realizada) -->
<div class="relative pl-7 pb-6">
<!-- Vertical connecting line -->
<div class="absolute left-3 top-3 bottom-0 w-0.5 bg-primary-container"></div>
<!-- Milestone Dot -->
<div class="absolute left-1 top-1.5 w-4 h-4 rounded-full bg-primary-container flex items-center justify-center ring-4 ring-primary-fixed/40">
<span class="material-symbols-outlined text-[10px] text-on-primary font-bold">inventory</span>
</div>
<!-- Card Container -->
<div class="bg-surface-container-lowest rounded-xl p-3.5 shadow-sm flex flex-col gap-2.5">
<div class="flex items-start justify-between gap-2">
<div>
<span class="font-label-sm text-label-sm uppercase font-semibold text-primary-container bg-surface-container px-2 py-0.5 rounded-full">Etapa 2 • Acopio</span>
<h3 class="font-headline-sm text-headline-sm text-on-surface mt-1 leading-snug">Recolección Física Realizada</h3>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant shrink-0 text-right">27 Oct • 16:15</span>
</div>
<div class="flex items-center gap-1.5 text-on-surface-variant">
<span class="material-symbols-outlined text-[16px] text-secondary">badge</span>
<span class="font-body-sm text-body-sm">
            Responsable: <strong class="font-semibold text-on-surface">Juan Pablo Pérez</strong> (#REC-4412 Recolector Asignado)
          </span>
</div>
<div class="flex items-center gap-1.5 text-on-surface-variant">
<span class="material-symbols-outlined text-[16px] text-secondary">pin_drop</span>
<span class="font-body-sm text-body-sm">
            Punto de acopio: <span class="text-on-surface font-medium">Edificio de Aulas y Laboratorios EPN, Aula 102</span>
</span>
</div>
<!-- Requisito HU-017: 2 Fotografías de evidencia en acopio -->
<div class="mt-1 flex flex-col gap-2">
<div class="flex items-center justify-between">
<span class="font-label-sm text-label-sm uppercase tracking-wide text-on-surface-variant flex items-center gap-1">
<span class="material-symbols-outlined text-[14px] text-primary-container">photo_camera</span>
              Recepción Física y Conteo de Cuadernos (2)
            </span>
<span class="font-code-sm text-code-sm text-primary-container font-semibold">Aula 102 EPN</span>
</div>
<div class="grid grid-cols-2 gap-2">
<!-- Photo 1 -->
<div class="relative rounded-lg overflow-hidden bg-surface-container aspect-[4/3] group cursor-pointer" onclick="toggleZoom(this)">
<img class="w-full h-full object-cover" data-alt="Quince cuadernos universitarios nuevos apilados en el mostrador del aula de acopio 102 de la Escuela Politécnica Nacional, listos para inventariado y embalaje institucional." src="https://lh3.googleusercontent.com/aida-public/AB6AXuC8wqo8c8cf_e0Y4AXoXPG6vlVHeAyAVeMJyLf0Jt2OvjOdV63FcQwVJeQgJm0_H_5IikFbSgS4uNflNge_8g3oBOG55s9gm9I-0cru6AtMDSrF0haoqQcxN2_LqmsZ82vBopw-exwfIiAgdXt8h6PLff6xkyto9Q4GliVT8SRfF6YCHYOaUYAjuZu_QfQbvfDYo0ecRFI_MsTQdUGSgenlZhJKui53c_nVsP1fb9O4my9lC1q7tgiDzg"/>
<div class="absolute inset-x-0 bottom-0 bg-gradient-to-t from-primary/90 to-transparent p-1.5 flex flex-col">
<span class="font-code-sm text-code-sm text-on-primary font-medium text-[10px] leading-tight">15 Cuadernos Univ.</span>
<span class="font-code-sm text-code-sm text-on-primary-fixed-variant text-[9px]">Revisión Técnica OK</span>
</div>
</div>
<!-- Photo 2 -->
<div class="relative rounded-lg overflow-hidden bg-surface-container aspect-[4/3] group cursor-pointer" onclick="toggleZoom(this)">
<img class="w-full h-full object-cover" data-alt="Cinco paquetes cerrados de útiles escolares con esferos, reglas y lápices rotulados bajo la campaña Donaty EPN en el escritorio de recolección de sistemas." src="https://lh3.googleusercontent.com/aida-public/AB6AXuBSFrC_TK0857pNf1_vC9ZfUFtuVAJfnW8t8f46LoiUsEHrhJk54jjpyEIoJfI53NtpNDVqQgvxAg3ZzQgwWk3hmqlcBgM1f9cpxFWZec-vYeGwajJExvFtmYPjLc_r86cznwesHMmrpxchsg-D_diBYBGjrqCmqPOCjdjp3AlyepR12X9bm_OoPAUQDXZsKUyukvxi_za0DYBXVcDvM3P8tdCEwYzuXXG1UPGPY0M-oE__aBkak1YLQQ"/>
<div class="absolute inset-x-0 bottom-0 bg-gradient-to-t from-primary/90 to-transparent p-1.5 flex flex-col">
<span class="font-code-sm text-code-sm text-on-primary font-medium text-[10px] leading-tight">5 Packs Útiles</span>
<span class="font-code-sm text-code-sm text-on-primary-fixed-variant text-[9px]">Etiquetado #DON-104</span>
</div>
</div>
</div>
</div>
</div>
</div>
<!-- ETAPA 1: Origen (Donación Registrada) -->
<div class="relative pl-7">
<!-- Milestone Dot -->
<div class="absolute left-1 top-1.5 w-4 h-4 rounded-full bg-surface-container-high flex items-center justify-center ring-4 ring-surface-variant">
<span class="material-symbols-outlined text-[10px] text-primary-container font-bold">flag</span>
</div>
<!-- Card Container -->
<div class="bg-surface-container-lowest rounded-xl p-3.5 shadow-sm flex flex-col gap-2.5">
<div class="flex items-start justify-between gap-2">
<div>
<span class="font-label-sm text-label-sm uppercase font-semibold text-on-surface-variant bg-surface-container px-2 py-0.5 rounded-full">Etapa 1 • Origen</span>
<h3 class="font-headline-sm text-headline-sm text-on-surface mt-1 leading-snug">Donación Registrada en Plataforma</h3>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant shrink-0 text-right">25 Oct • 09:30</span>
</div>
<div class="flex items-center gap-1.5 text-on-surface-variant">
<span class="material-symbols-outlined text-[16px] text-secondary">person</span>
<span class="font-body-sm text-body-sm">
            Registrado por: <strong class="font-semibold text-on-surface">María Elena Morales</strong> (Donante)
          </span>
</div>
<!-- Requisito HU-017: Mensaje informativo de etapa 1 -->
<div class="bg-surface-container-low rounded-lg p-2.5 flex items-center gap-2.5">
<span class="material-symbols-outlined text-on-surface-variant text-[18px] shrink-0">info</span>
<p class="font-body-sm text-body-sm text-on-surface-variant">
            Registro inicial en plataforma. No requiere evidencia fotográfica previa.
          </p>
</div>
</div>
</div>
</div>
<!-- Requisitos HU-017: Botones Inferiores Adaptados al Donante -->
<div class="px-gutter mt-6 flex flex-col gap-2.5">
<!-- Descargar Certificado de Donación (PDF) -->
<button class="w-full bg-surface-container-lowest text-primary-container py-3.5 px-4 rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 active:scale-95 transition-all shadow-sm" id="btn-cert">
<span class="material-symbols-outlined text-[20px] text-secondary">download</span>
<span>Descargar Certificado de Donación (PDF)</span>
</button>
<!-- Abrir Chat con Recolector Juan Pablo Pérez (Enlace a HU-018) -->
<button class="w-full bg-primary-container text-on-primary py-3.5 px-4 rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 active:scale-95 transition-all shadow-sm" id="btn-chat">
<span class="material-symbols-outlined text-[20px]">forum</span>
<span>Abrir Chat con Recolector Juan Pablo Pérez</span>
</button>
<!-- Volver a Mis Donaciones -->
<button class="w-full bg-surface-container text-on-surface py-3 px-4 rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 active:scale-95 transition-colors" onclick="history.back()">
<span class="material-symbols-outlined text-[18px]">arrow_back</span>
<span>Volver a Mis Donaciones</span>
</button>
</div>
<!-- Interactive Modal for Comprobante Digital -->
<div class="fixed inset-0 z-50 bg-primary/70 backdrop-blur-sm hidden items-center justify-center p-4" id="modal-comprobante">
<div class="bg-surface-container-lowest rounded-xl p-5 w-full max-w-sm shadow-xl flex flex-col gap-3">
<div class="flex items-center justify-between">
<div class="flex items-center gap-2">
<span class="material-symbols-outlined text-on-tertiary-container text-[22px]">verified</span>
<h3 class="font-headline-sm text-headline-sm text-primary-container">Comprobante Oficial</h3>
</div>
<button class="w-8 h-8 rounded-full bg-surface-container flex items-center justify-center text-on-surface-variant hover:text-on-surface" id="btn-close-modal">
<span class="material-symbols-outlined text-[18px]">close</span>
</button>
</div>
<div class="bg-surface-container-low rounded-lg p-3 text-center flex flex-col items-center gap-2">
<span class="material-symbols-outlined text-tertiary-container text-[36px]">receipt_long</span>
<span class="font-headline-sm text-headline-sm text-on-surface">Acta #ACT-2024-889</span>
<span class="font-label-sm text-label-sm text-secondary uppercase font-semibold">Cierre de Entrega Satisfactorio</span>
</div>
<div class="space-y-1.5 font-body-sm text-body-sm text-on-surface">
<div class="flex justify-between py-1 bg-surface-container/50 px-2 rounded">
<span class="text-on-surface-variant">Donante:</span>
<strong class="font-semibold">María Elena Morales</strong>
</div>
<div class="flex justify-between py-1 bg-surface-container/50 px-2 rounded">
<span class="text-on-surface-variant">Receptor:</span>
<strong class="font-semibold">Casa Hogar San Francisco</strong>
</div>
<div class="flex justify-between py-1 bg-surface-container/50 px-2 rounded">
<span class="text-on-surface-variant">Recolector:</span>
<strong class="font-semibold">Juan Pablo Pérez (#REC-4412)</strong>
</div>
<div class="flex justify-between py-1 bg-surface-container/50 px-2 rounded">
<span class="text-on-surface-variant">Fecha y Hora:</span>
<span>28 Oct 2024, 15:45 GMT-5</span>
</div>
<div class="flex justify-between py-1 bg-surface-container/50 px-2 rounded">
<span class="text-on-surface-variant">Validación:</span>
<span class="text-on-tertiary-container font-medium flex items-center gap-0.5">
<span class="material-symbols-outlined text-[14px]">lock</span> Bloque Criptográfico EPN
          </span>
</div>
</div>
<button class="mt-2 w-full bg-primary-container text-on-primary py-2.5 rounded-lg font-label-md text-label-md flex items-center justify-center gap-2" id="btn-modal-descargar">
<span class="material-symbols-outlined text-[16px]">file_download</span>
<span>Guardar en Dispositivo</span>
</button>
</div>
</div>
<!-- Toast notification element -->
<div class="fixed bottom-6 inset-x-4 max-w-sm mx-auto z-50 bg-inverse-surface text-inverse-on-surface px-4 py-3 rounded-lg shadow-xl flex items-center gap-3 transform translate-y-24 opacity-0 transition-all duration-300 pointer-events-none" id="toast-notification">
<span class="material-symbols-outlined text-[20px] text-tertiary-fixed" id="toast-icon">check_circle</span>
<span class="font-body-sm text-body-sm leading-snug" id="toast-message">Acción completada con éxito.</span>
</div>
</div>
<script>
  // Handlers for Donor Actions
  const btnComprobante = document.getElementById('btn-comprobante');
  const modalComprobante = document.getElementById('modal-comprobante');
  const btnCloseModal = document.getElementById('btn-close-modal');
  const btnCert = document.getElementById('btn-cert');
  const btnChat = document.getElementById('btn-chat');
  const toast = document.getElementById('toast-notification');
  const toastMessage = document.getElementById('toast-message');

  function showToast(msg, icon = 'check_circle') {
    if (!toast) return;
    toastMessage.textContent = msg;
    document.getElementById('toast-icon').textContent = icon;
    toast.classList.remove('translate-y-24', 'opacity-0');
    toast.classList.add('translate-y-0', 'opacity-100');
    setTimeout(() => {
      toast.classList.add('translate-y-24', 'opacity-0');
      toast.classList.remove('translate-y-0', 'opacity-100');
    }, 2800);
  }

  if (btnComprobante && modalComprobante) {
    btnComprobante.addEventListener('click', () => {
      modalComprobante.classList.remove('hidden');
      modalComprobante.classList.add('flex');
    });
  }

  if (btnCloseModal && modalComprobante) {
    btnCloseModal.addEventListener('click', () => {
      modalComprobante.classList.add('hidden');
      modalComprobante.classList.remove('flex');
    });
  }

  const btnModalDescargar = document.getElementById('btn-modal-descargar');
  if (btnModalDescargar) {
    btnModalDescargar.addEventListener('click', () => {
      modalComprobante.classList.add('hidden');
      modalComprobante.classList.remove('flex');
      showToast('Comprobante digital #ACT-2024-889 descargado en PDF.', 'download_done');
    });
  }

  if (btnCert) {
    btnCert.addEventListener('click', () => {
      showToast('Generando Certificado Institucional EPN en PDF...', 'picture_as_pdf');
    });
  }

  if (btnChat) {
    btnChat.addEventListener('click', () => {
      showToast('Conectando con la sala de chat de Juan Pablo Pérez (HU-018)...', 'forum');
    });
  }

  function toggleZoom(el) {
    el.classList.toggle('scale-95');
    setTimeout(() => el.classList.remove('scale-95'), 180);
    showToast('Visualizando registro fotográfico con sello EPN', 'zoom_in');
  }
</script></main></body></html>