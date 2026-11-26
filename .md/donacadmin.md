<!DOCTYPE html><html class="light" lang="es"><head><meta charset="utf-8"><meta content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover" name="viewport"><meta content="mobile_tab" name="shell-type"><title>Donaty EPN - Admin</title><link href="https://fonts.googleapis.com" rel="preconnect"><link crossorigin="" href="https://fonts.gstatic.com" rel="preconnect"><link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;family=Outfit:wght@600;700&amp;display=swap" rel="stylesheet"><link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,100..700,0..1,-50..200" rel="stylesheet">
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&amp;display=swap" rel="stylesheet"><script src="https://cdn.tailwindcss.com"></script><script id="tailwind-config">tailwind.config = { darkMode: "class", theme: { extend: { "colors": { "on-primary-fixed": "#001c3b", "surface-container": "#e7eeff", "secondary-fixed-dim": "#ffb77d", "surface-variant": "#d8e3fb", "tertiary": "#00130a", "on-tertiary-container": "#009f6e", "on-primary": "#ffffff", "on-tertiary": "#ffffff", "on-primary-fixed-variant": "#314769", "on-primary-container": "#778db2", "primary-fixed": "#d5e3ff", "on-surface": "#111c2d", "surface": "#f9f9ff", "inverse-primary": "#b1c7f0", "background": "#f9f9ff", "secondary-container": "#fe932c", "on-secondary-fixed": "#2f1500", "surface-dim": "#cfdaf2", "inverse-on-surface": "#ecf1ff", "on-error-container": "#93000a", "on-error": "#ffffff", "tertiary-fixed-dim": "#4edea3", "secondary-fixed": "#ffdcc3", "error": "#ba1a1a", "surface-container-highest": "#d8e3fb", "on-surface-variant": "#44474e", "surface-container-low": "#f0f3ff", "inverse-surface": "#263143", "primary-container": "#0b2545", "secondary": "#904d00", "on-secondary": "#ffffff", "outline-variant": "#c4c6cf", "on-tertiary-fixed-variant": "#005236", "on-tertiary-fixed": "#002113", "tertiary-fixed": "#6ffbbe", "on-background": "#111c2d", "primary": "#001026", "on-secondary-fixed-variant": "#6e3900", "error-container": "#ffdad6", "tertiary-container": "#002b1b", "outline": "#74777f", "surface-bright": "#f9f9ff", "on-secondary-container": "#663500", "primary-fixed-dim": "#b1c7f0", "surface-container-lowest": "#ffffff", "surface-container-high": "dee8ff", "surface-tint": "#495f82" }, "borderRadius": { "DEFAULT": "0.25rem", "lg": "0.5rem", "xl": "0.75rem", "full": "9999px" }, "spacing": { "gutter": "1rem", "space-xl": "2rem", "gutter-tablet": "1.5rem", "space-lg": "1.5rem", "space-xs": "0.25rem", "margin": "1rem", "space-sm": "0.5rem", "margin-tablet": "2rem", "space-md": "1rem" }, "fontFamily": { "body-lg": ["Inter"], "headline-md": ["Outfit"], "label-md": ["Inter"], "headline-lg-mobile": ["Outfit"], "code-sm": ["Inter"], "label-lg": ["Inter"], "headline-sm": ["Outfit"], "label-sm": ["Inter"], "headline-lg": ["Outfit"], "body-sm": ["Inter"], "display-lg": ["Outfit"], "body-md": ["Inter"] }, "fontSize": { "body-lg": ["16px", { "lineHeight": "24px", "fontWeight": "400" }], "headline-md": ["22px", { "lineHeight": "28px", "letterSpacing": "-0.01em", "fontWeight": "600" }], "label-md": ["12px", { "lineHeight": "16px", "letterSpacing": "0.02em", "fontWeight": "600" }], "headline-lg-mobile": ["26px", { "lineHeight": "32px", "letterSpacing": "-0.01em", "fontWeight": "700" }], "code-sm": ["12px", { "lineHeight": "16px", "letterSpacing": "0.05em", "fontWeight": "500" }], "label-lg": ["14px", { "lineHeight": "20px", "letterSpacing": "0.01em", "fontWeight": "600" }], "headline-sm": ["18px", { "lineHeight": "24px", "fontWeight": "600" }], "label-sm": ["11px", { "lineHeight": "14px", "letterSpacing": "0.04em", "fontWeight": "700" }], "headline-lg": ["30px", { "lineHeight": "38px", "letterSpacing": "-0.015em", "fontWeight": "700" }], "body-sm": ["12px", { "lineHeight": "16px", "fontWeight": "400" }], "display-lg": ["36px", { "lineHeight": "44px", "letterSpacing": "-0.02em", "fontWeight": "700" }], "body-md": ["14px", { "lineHeight": "20px", "fontWeight": "400" }] } } } };</script><style>@layer base{html,body{width:100%;margin:0;padding:0;}body{overscroll-behavior:none;background-color:#f9f9ff;}.pb-safe{padding-bottom:env(safe-area-inset-bottom,0px);}.pt-safe{padding-top:env(safe-area-inset-top,0px);}main>:first-child{margin-top:0!important;}main>:last-child{margin-bottom:0!important;}}::-webkit-scrollbar{display:none;}</style></head><body class="bg-surface font-body-md text-body-md text-on-surface flex flex-col min-h-screen antialiased"><header class="fixed top-0 inset-x-0 z-50 bg-surface/85 backdrop-blur-xl shadow-[0_1px_8px_rgba(11,37,69,0.04)] pt-safe"><div class="h-16 px-gutter flex items-center justify-between"><div class="flex items-center gap-space-sm"><button aria-label="Menú Principal" class="w-11 h-11 min-w-[44px] min-h-[44px] rounded-lg flex items-center justify-center text-primary-container hover:bg-surface-container/60 transition-colors"><span class="material-symbols-outlined text-[24px]">menu</span></button><div class="flex items-center gap-2"><div class="w-7 h-7 rounded-lg bg-primary-container flex items-center justify-center shadow-sm"><span class="material-symbols-outlined text-on-primary text-[17px]">account_balance</span></div><div class="flex flex-col leading-none"><span class="font-headline-sm text-headline-sm text-primary-container tracking-tight">DONATY<span class="text-secondary-container ml-0.5">EPN</span></span><span class="font-label-sm text-[10px] text-on-surface-variant font-bold tracking-wider uppercase">Panel Admin</span></div></div></div><div class="flex items-center gap-space-xs"><div class="w-8 h-8 rounded-full bg-primary flex items-center justify-center"><span class="material-symbols-outlined text-on-primary text-[18px]">person</span></div></div></div></header><main class="flex-1 flex flex-col relative w-full pt-16 pb-28 bg-surface"><div class="flex flex-col w-full">
<div class="px-gutter pt-2 pb-4 flex flex-col gap-1">
<div class="flex items-center gap-1.5 text-secondary">
<span class="material-symbols-outlined text-[18px]">verified_user</span>
<span class="font-label-sm text-label-sm uppercase tracking-wider font-bold">Gestión de Logística &amp; Custodia</span>
</div>
<h1 class="font-headline-lg-mobile text-headline-lg-mobile text-primary-container tracking-tight">Supervisión de Donaciones</h1>
<p class="font-body-md text-body-md text-on-surface-variant">Consulta general, trazabilidad y asignación de recolectores autorizados.</p>
</div>
<div class="px-gutter pb-4">
<div class="bg-secondary-fixed text-on-secondary-fixed rounded-xl p-4 shadow-sm flex items-start gap-3 relative overflow-hidden">
<div class="absolute -right-4 -bottom-4 w-24 h-24 bg-secondary-container/20 rounded-full blur-xl pointer-events-none"></div>
<div class="w-10 h-10 rounded-lg bg-secondary-container text-on-primary flex items-center justify-center shrink-0 shadow-sm mt-0.5">
<span class="material-symbols-outlined text-[24px]">assignment_late</span>
</div>
<div class="flex-1 flex flex-col gap-1">
<div class="flex items-center justify-between">
<span class="font-label-lg text-label-lg font-bold text-on-secondary-fixed">Atención Inmediata</span>
<span class="bg-secondary-container text-on-primary text-[11px] font-bold px-2 py-0.5 rounded-full shadow-xs">Prioridad Alta</span>
</div>
<p class="font-body-sm text-body-sm text-on-secondary-fixed-variant leading-relaxed">
          Existen <strong class="font-semibold text-on-secondary-fixed">5 donaciones sin recolector asignado</strong> esperando verificación para retiro en campus y puntos aliados.
        </p>
<button class="self-start mt-1.5 flex items-center gap-1 font-label-md text-label-md text-secondary hover:text-on-secondary-fixed font-bold transition-colors" id="quick-filter-pending-btn">
<span class="">Filtrar pendientes ahora</span>
<span class="material-symbols-outlined text-[16px]">arrow_forward</span>
</button>
</div>
</div>
</div>
<div class="px-gutter pb-3 flex flex-col gap-2">
<div class="relative w-full">
<div class="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none text-on-surface-variant">
<span class="material-symbols-outlined text-[20px]">search</span>
</div>
<input class="w-full h-12 pl-10 pr-10 bg-surface-container-lowest text-on-surface placeholder:text-on-surface-variant/70 rounded-xl font-body-md text-body-md shadow-sm outline-none focus:bg-surface-container-low transition-all" id="searchInput" placeholder="Buscar por #DON-EPN, bien o donante..." type="text">
<button aria-label="Limpiar búsqueda" class="absolute inset-y-0 right-0 pr-3.5 flex items-center text-on-surface-variant hover:text-primary transition-colors hidden" id="clearSearchBtn">
<span class="material-symbols-outlined text-[18px]">cancel</span>
</button>
</div>
<div class="flex items-center justify-between pt-1">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase font-bold tracking-wider">Campaña Institucional</span>
<span class="font-code-sm text-code-sm text-on-surface-variant/70">Período 2024-B</span>
</div>
<div class="flex items-center gap-2 overflow-x-auto pb-1 scrollbar-none -mx-gutter px-gutter" id="campaignFilterContainer">
<button class="campaign-chip active shrink-0 px-3.5 py-1.5 rounded-full text-label-sm font-label-sm bg-primary-container text-on-primary shadow-sm transition-all flex items-center gap-1" data-campaign="all">
<span class="material-symbols-outlined text-[16px]">apps</span>
<span class="">Todas las campañas</span>
</button>
<button class="campaign-chip shrink-0 px-3.5 py-1.5 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-sm hover:bg-surface-container transition-all flex items-center gap-1" data-campaign="utiles">
<span class="material-symbols-outlined text-[16px]">school</span>
<span class="">Útiles Escolares 2024</span>
</button>
<button class="campaign-chip shrink-0 px-3.5 py-1.5 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-sm hover:bg-surface-container transition-all flex items-center gap-1" data-campaign="computo">
<span class="material-symbols-outlined text-[16px]">laptop_mac</span>
<span class="">Equipos de Cómputo EPN</span>
</button>
<button class="campaign-chip shrink-0 px-3.5 py-1.5 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-sm hover:bg-surface-container transition-all flex items-center gap-1" data-campaign="abrigos">
<span class="material-symbols-outlined text-[16px]">dry_cleaning</span>
<span class="">Abrigos y Frazadas</span>
</button>
</div>
</div>
<div class="px-gutter pb-4">
<div class="flex items-center justify-between mb-2">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase font-bold tracking-wider">Estado Logístico</span>
<span class="font-label-sm text-label-sm text-primary font-bold" id="activeCountLabel">18 registros</span>
</div>
<div class="flex items-center gap-2 overflow-x-auto pb-1 scrollbar-none -mx-gutter px-gutter" id="statusFilterContainer">
<button class="status-pill active shrink-0 px-3 py-1 rounded-full text-label-sm font-label-sm bg-primary-container text-on-primary shadow-xs transition-all flex items-center gap-1.5" data-status="all">
<span class="">Todos</span>
<span class="px-1.5 py-0.2 bg-on-primary/20 text-on-primary rounded-full text-[10px]">18</span>
</button>
<button class="status-pill shrink-0 px-3 py-1 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-xs hover:bg-surface-container transition-all flex items-center gap-1.5" data-status="pendiente">
<span class="w-2 h-2 rounded-full bg-secondary-container"></span>
<span class="">Pendiente Asignación</span>
<span class="px-1.5 py-0.2 bg-secondary-fixed text-on-secondary-fixed rounded-full text-[10px] font-bold">5</span>
</button>
<button class="status-pill shrink-0 px-3 py-1 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-xs hover:bg-surface-container transition-all flex items-center gap-1.5" data-status="asignada">
<span class="w-2 h-2 rounded-full bg-surface-tint"></span>
<span class="">Asignada / Por Recolectar</span>
<span class="px-1.5 py-0.2 bg-surface-container text-primary-container rounded-full text-[10px] font-bold">6</span>
</button>
<button class="status-pill shrink-0 px-3 py-1 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-xs hover:bg-surface-container transition-all flex items-center gap-1.5" data-status="ruta">
<span class="w-2 h-2 rounded-full bg-on-tertiary-container"></span>
<span class="">En Custodia / Ruta</span>
<span class="px-1.5 py-0.2 bg-tertiary-fixed text-on-tertiary-fixed rounded-full text-[10px] font-bold">4</span>
</button>
<button class="status-pill shrink-0 px-3 py-1 rounded-full text-label-sm font-label-sm bg-surface-container-lowest text-on-surface-variant shadow-xs hover:bg-surface-container transition-all flex items-center gap-1.5" data-status="entregado">
<span class="w-2 h-2 rounded-full bg-outline"></span>
<span class="">Entregado</span>
<span class="px-1.5 py-0.2 bg-surface-container-high text-on-surface rounded-full text-[10px] font-bold">3</span>
</button>
</div>
</div>
<div class="px-gutter flex flex-col gap-space-md" id="donationsFeed">
<article class="donation-card bg-surface-container-lowest rounded-xl p-4 shadow-sm flex flex-col gap-3 transition-all hover:shadow-md" data-campaign="utiles" data-donation-id="DON-EPN-2024-104" data-status="pendiente">
<div class="flex items-start justify-between gap-2">
<div class="flex flex-col">
<div class="flex items-center gap-2">
<span class="font-code-sm text-code-sm font-bold text-primary-container">#DON-EPN-2024-104</span>
<span class="px-2 py-0.5 rounded-full font-label-sm text-[10px] uppercase font-bold bg-secondary-fixed text-on-secondary-fixed flex items-center gap-1">
<span class="w-1.5 h-1.5 rounded-full bg-secondary-container animate-pulse"></span>
              Pendiente Asignación
            </span>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant mt-0.5 flex items-center gap-1">
<span class="material-symbols-outlined text-[15px]">event</span> Registrada hoy, 09:20 AM
          </span>
</div>
<div class="w-8 h-8 rounded-lg bg-secondary-fixed-dim/30 flex items-center justify-center text-secondary">
<span class="material-symbols-outlined text-[20px]">warning</span>
</div>
</div>
<div class="flex gap-3 bg-surface-container-low rounded-lg p-3 items-center">
<div class="w-16 h-16 rounded-lg bg-cover bg-center shrink-0 overflow-hidden shadow-xs" data-alt="Paquete escolar compuesto por quince cuadernos universitarios de espiral azul y cinco cajas de lápices de colores Faber-Castell empacados cuidadosamente sobre una mesa blanca institucional iluminada con luz natural suave y tonos sobrios" style="background-image: url('https://lh3.googleusercontent.com/aida-public/AB6AXuCSVDHhtdY4xOUSpycCYrFhtLWNbUHvAUwxTH05EJ8vFGnURtOzw0Ru_WN6leqOjbxX36jvA9CADVQAJwn_AyIlj_QmgUOBopk2SbUgpgvTh_juOV4mL2WgZVGYCT5aGfSE5c-tkFNcJsqHuz7BYnYeDcsjN2eEwgvjSUSQq4YmK_0tYXmgkFND1VVNppr0iT5ZAzDKZBmXfIN3a1bS62tE68hyx5RfmGD2mJLRAq2JVDyKVdYRZG0doA')"></div>
<div class="flex flex-col min-w-0"><div class="flex items-center gap-1.5 text-secondary font-bold text-[12px] uppercase tracking-wider"><span class="material-symbols-outlined text-[15px]">campaign</span><span class="">Campaña: Útiles Escolares 2024</span></div><h2 class="font-headline-sm text-headline-sm text-primary-container truncate font-bold mt-0.5">15 Cuadernos y 5 Cajas Faber-Castell</h2><div class="flex items-center gap-1.5 mt-0.5 text-on-surface-variant font-body-sm text-body-sm"><span class="material-symbols-outlined text-[15px]">person</span><span class="truncate font-medium text-on-surface">Donante: Carlos Mendoza</span></div></div>
</div>
<div class="bg-surface-container-high/60 rounded-lg p-2.5 flex items-center justify-between text-body-sm">
<div class="flex items-center gap-2">
<span class="material-symbols-outlined text-[18px] text-secondary">location_on</span>
<span class="text-on-surface text-body-sm">Facultad de Sistemas - Edif. 20</span>
</div>
<span class="font-label-sm text-[11px] font-bold text-secondary-container uppercase">Retiro Urgente</span>
</div>
<div class="flex items-center gap-2 pt-1">
<button class="assign-collector-btn flex-1 h-11 bg-primary-container text-on-primary rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 shadow-sm active:scale-98 transition-all hover:bg-primary">
<span class="material-symbols-outlined text-[20px]">person_add</span>
<span class="">Asignar Recolector</span>
</button>
<button class="view-detail-btn px-4 h-11 bg-surface-container text-primary-container rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-1 active:scale-98 transition-all hover:bg-surface-variant">
<span class="material-symbols-outlined text-[18px]">visibility</span>
<span class="">Detalle</span>
</button>
</div>
</article>
<article class="donation-card bg-surface-container-lowest rounded-xl p-4 shadow-sm flex flex-col gap-3 transition-all hover:shadow-md" data-campaign="computo" data-donation-id="DON-EPN-2024-098" data-status="asignada">
<div class="flex items-start justify-between gap-2">
<div class="flex flex-col">
<div class="flex items-center gap-2">
<span class="font-code-sm text-code-sm font-bold text-primary-container">#DON-EPN-2024-098</span>
<span class="px-2 py-0.5 rounded-full font-label-sm text-[10px] uppercase font-bold bg-surface-container text-primary-container flex items-center gap-1">
<span class="w-1.5 h-1.5 rounded-full bg-surface-tint"></span>
              Asignada a Recolector
            </span>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant mt-0.5 flex items-center gap-1">
<span class="material-symbols-outlined text-[15px]">event</span> Asignada hoy, 08:45 AM
          </span>
</div>
<div class="w-8 h-8 rounded-lg bg-surface-container flex items-center justify-center text-primary-container">
<span class="material-symbols-outlined text-[20px]">badge</span>
</div>
</div>
<div class="flex gap-3 bg-surface-container-low rounded-lg p-3 items-center">
<div class="w-16 h-16 rounded-lg bg-cover bg-center shrink-0 overflow-hidden shadow-xs" data-alt="Tres computadoras portátiles profesionales marca Lenovo ThinkPad de color negro mate alineadas sobre un escritorio de laboratorio universitario con etiquetas de inventario tecnológico y sellos de custodia académica" style="background-image: url('https://lh3.googleusercontent.com/aida-public/AB6AXuCEydarjM1o6_3veOzF8SHE1IpPO3_VIlf2ddtIktQJWcnzC2WIYmpPlILr2maTzcKy8lWHyH3XRW2Nmk6r-6PP7OO8oCBohJblX0HfDw2QiGpzDI5ueSkcV5leMoERUrluUt2TBMoirLsHxOq3X4YbLoWgJuNC7IhIz4yquAQuA5L3BQHtwvhAhGwrSmtC_Z_OpjDUQVy2YHMdHXnD3TlvQ3zr5AAZnL5yxlf1h14-i6U1zaGLHDnRkQ')"></div>
<div class="flex flex-col min-w-0"><div class="flex items-center gap-1.5 text-secondary font-bold text-[12px] uppercase tracking-wider"><span class="material-symbols-outlined text-[15px]">campaign</span><span class="">Campaña: Equipos de Cómputo EPN</span></div><h2 class="font-headline-sm text-headline-sm text-primary-container truncate font-bold mt-0.5">3 Laptops Lenovo ThinkPad i5</h2><div class="flex items-center gap-1.5 mt-0.5 text-on-surface-variant font-body-sm text-body-sm"><span class="material-symbols-outlined text-[15px]">school</span><span class="truncate font-medium text-on-surface">Donante: Ing. Patricia Torres</span></div></div>
</div>
<div class="bg-surface-container rounded-lg p-3 flex flex-col gap-1.5">
<div class="flex items-center justify-between">
<span class="font-label-sm text-label-sm text-on-surface-variant font-bold uppercase">Recolector Asignado</span>
<span class="font-label-sm text-[10px] bg-tertiary-fixed text-on-tertiary-fixed px-1.5 py-0.5 rounded font-bold flex items-center gap-1">
<span class="material-symbols-outlined text-[12px]">verified</span>
            Acreditado EPN
          </span>
</div>
<div class="flex items-center gap-2.5">
<div class="w-7 h-7 rounded-full bg-primary-container text-on-primary flex items-center justify-center text-xs font-bold font-headline-sm">
            JP
          </div>
<div class="flex flex-col">
<span class="font-label-lg text-label-lg text-on-surface font-semibold">Juan Pablo Pérez</span>
<span class="font-body-sm text-body-sm text-on-surface-variant flex items-center gap-1">
<span class="material-symbols-outlined text-[13px]">phone</span> +593 99 432 1098 • C.I. 1726...
            </span>
</div>
</div>
</div>
<div class="flex items-center gap-2 pt-1">
<button class="reassign-btn flex-1 h-11 bg-surface-container-high text-primary-container rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 active:scale-98 transition-all hover:bg-surface-dim">
<span class="material-symbols-outlined text-[20px]">sync_alt</span>
<span class="">Reasignar Recolector</span>
</button>
<button class="view-detail-btn px-4 h-11 bg-surface-container text-primary-container rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-1 active:scale-98 transition-all hover:bg-surface-variant">
<span class="material-symbols-outlined text-[18px]">visibility</span>
<span class="">Detalle</span>
</button>
</div>
</article>
<article class="donation-card bg-surface-container-lowest rounded-xl p-4 shadow-sm flex flex-col gap-3 transition-all hover:shadow-md" data-campaign="utiles" data-donation-id="DON-EPN-2024-082" data-status="ruta">
<div class="flex items-start justify-between gap-2">
<div class="flex flex-col">
<div class="flex items-center gap-2">
<span class="font-code-sm text-code-sm font-bold text-primary-container">#DON-EPN-2024-082</span>
<span class="px-2 py-0.5 rounded-full font-label-sm text-[10px] uppercase font-bold bg-tertiary-fixed text-on-tertiary-fixed flex items-center gap-1">
<span class="material-symbols-outlined text-[12px]">local_shipping</span>
              En Ruta / En Custodia
            </span>
</div>
<span class="font-body-sm text-body-sm text-on-surface-variant mt-0.5 flex items-center gap-1">
<span class="material-symbols-outlined text-[15px]">timer</span> Check-in físico verificado a las 10:05 AM
          </span>
</div>
<div class="w-8 h-8 rounded-lg bg-tertiary-fixed-dim/30 flex items-center justify-center text-on-tertiary-container">
<span class="material-symbols-outlined text-[20px]">route</span>
</div>
</div>
<div class="flex gap-3 bg-surface-container-low rounded-lg p-3 items-center">
<div class="w-16 h-16 rounded-lg bg-cover bg-center shrink-0 overflow-hidden shadow-xs" data-alt="Caja sellada institucional que contiene veinte kits de geometría técnica y compases de precisión metálicos ordenados para estudiantes de ciencias e ingeniería en la Escuela Politécnica Nacional" style="background-image: url('https://lh3.googleusercontent.com/aida-public/AB6AXuA8tK8IEQxqiVXcsD52ltvhDkVdav-4Zfe2Fm_0LS3_WSoUmJahKGLTBN3nGYGvTEvvwruFN0y0LAhfQo5BeO6S1Vl0WbCESdP1bP3phi2IvKaCXpdsQab8Ub0SNZuElHq854wBhvqkgf5FLm-veR0JjRc8waj2LbgB4m_zxxl6mIfaPvwFChicZ2rEMgFjPNQwTiCJ_iEddjGNi8TAY3PiRDIQfgaMlTEdsCR_G1G72RolxhHr75I8rw')"></div>
<div class="flex flex-col min-w-0"><div class="flex items-center gap-1.5 text-secondary font-bold text-[12px] uppercase tracking-wider"><span class="material-symbols-outlined text-[15px]">campaign</span><span class="">Campaña: Útiles Escolares 2024</span></div><h2 class="font-headline-sm text-headline-sm text-primary-container truncate font-bold mt-0.5">20 Kits de Geometría y Compases</h2><div class="flex items-center gap-1.5 mt-0.5 text-on-surface-variant font-body-sm text-body-sm"><span class="material-symbols-outlined text-[15px]">person</span><span class="truncate font-medium text-on-surface">Donante: Arq. Fernando Reyes</span></div></div>
</div>
<div class="bg-surface-container-low rounded-lg p-3 flex flex-col gap-2">
<div class="flex items-center justify-between">
<div class="flex items-center gap-2">
<div class="w-6 h-6 rounded-full bg-tertiary-fixed text-on-tertiary-fixed flex items-center justify-center text-[10px] font-bold">
              AM
            </div>
<span class="font-label-sm text-label-sm text-on-surface font-semibold">Ana Sofía Morales</span>
</div>
<span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-tertiary-fixed-dim/40 text-on-tertiary-fixed flex items-center gap-1">
<span class="w-1.5 h-1.5 rounded-full bg-on-tertiary-container animate-ping"></span>
            En traslado vehicular
          </span>
</div>
<div class="bg-surface-container-high/60 rounded-md p-2 flex items-center gap-2 text-on-surface-variant">
<span class="material-symbols-outlined text-[17px] text-outline">lock</span>
<span class="font-body-sm text-body-sm font-medium text-on-surface">Reasignación bloqueada (En ruta física hacia bodega central)</span>
</div>
</div>
<div class="flex items-center gap-2 pt-1">
<button class="track-btn flex-1 h-11 bg-primary-container text-on-primary rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-2 active:scale-98 transition-all hover:bg-primary shadow-sm">
<span class="material-symbols-outlined text-[20px]">location_searching</span>
<span class="">Rastrear Entrega</span>
</button>
<button class="view-detail-btn px-4 h-11 bg-surface-container text-primary-container rounded-lg font-label-lg text-label-lg flex items-center justify-center gap-1 active:scale-98 transition-all hover:bg-surface-variant">
<span class="material-symbols-outlined text-[18px]">visibility</span>
<span class="">Detalle</span>
</button>
</div>
</article>
</div>
<div class="hidden px-gutter py-12 flex-col items-center justify-center text-center gap-3" id="emptyState">
<div class="w-16 h-16 rounded-full bg-surface-container flex items-center justify-center text-on-surface-variant mb-1">
<span class="material-symbols-outlined text-[32px]">inventory_2</span>
</div>
<h3 class="font-headline-sm text-headline-sm text-primary-container">Sin resultados para el filtro</h3>
<p class="font-body-sm text-body-sm text-on-surface-variant max-w-xs">No se encontraron donaciones con los criterios de búsqueda seleccionados. Intenta restablecer los filtros.</p>
<button class="mt-2 px-4 py-2 bg-primary-container text-on-primary rounded-lg font-label-md text-label-md" id="resetFiltersBtn">
      Restablecer todos los filtros
    </button>
</div>
<div class="fixed inset-0 z-50 bg-primary/60 backdrop-blur-sm flex items-end sm:items-center justify-center hidden opacity-0 transition-opacity duration-200" id="assignModal">
<div class="w-full sm:max-w-md bg-surface-container-lowest rounded-t-2xl sm:rounded-2xl p-5 shadow-2xl flex flex-col gap-4 transform transition-transform duration-200 translate-y-full sm:translate-y-0">
<div class="flex items-center justify-between">
<div class="flex flex-col">
<span class="font-label-sm text-label-sm uppercase text-secondary font-bold">Asignación Logística</span>
<h2 class="font-headline-sm text-headline-sm text-primary-container" id="modalDonationTitle">#DON-EPN-2024-104</h2>
</div>
<button aria-label="Cerrar modal" class="w-9 h-9 rounded-full bg-surface-container flex items-center justify-center text-on-surface hover:bg-surface-variant transition-colors" id="closeModalBtn">
<span class="material-symbols-outlined text-[20px]">close</span>
</button>
</div>
<div class="flex flex-col gap-1 bg-surface-container-low p-3 rounded-xl">
<span class="font-label-sm text-label-sm text-on-surface-variant uppercase font-bold">Bien a recolectar</span>
<span class="font-body-md text-body-md text-on-surface font-semibold" id="modalDonationItems">15 Cuadernos y 5 Cajas Faber-Castell</span>
<span class="font-body-sm text-body-sm text-on-surface-variant" id="modalDonationLocation">Ubicación: Edificio de Sistemas, EPN</span>
</div>
<div class="flex flex-col gap-2">
<label class="font-label-sm text-label-sm text-on-surface-variant uppercase font-bold">Seleccionar Recolector Certificado</label>
<div class="flex flex-col gap-2" id="collectorsList">
<label class="collector-option flex items-center justify-between p-3 rounded-xl bg-surface-container-low cursor-pointer transition-all hover:bg-surface-container">
<div class="flex items-center gap-3">
<input checked="" class="accent-primary-container w-4 h-4" name="collector" type="radio" value="Juan Pablo Pérez">
<div class="flex flex-col">
<span class="font-label-lg text-label-lg text-on-surface font-bold">Juan Pablo Pérez</span>
<span class="font-body-sm text-body-sm text-on-surface-variant">Vehículo Institucional 04 • 2 retiros hoy</span>
</div>
</div>
<span class="font-label-sm text-[10px] bg-tertiary-fixed text-on-tertiary-fixed px-1.5 py-0.5 rounded font-bold">Disponible</span>
</label>
<label class="collector-option flex items-center justify-between p-3 rounded-xl bg-surface-container-low cursor-pointer transition-all hover:bg-surface-container">
<div class="flex items-center gap-3">
<input class="accent-primary-container w-4 h-4" name="collector" type="radio" value="David Alejandro Guamán">
<div class="flex flex-col">
<span class="font-label-lg text-label-lg text-on-surface font-bold">David Guamán</span>
<span class="font-body-sm text-body-sm text-on-surface-variant">Moto Acreditada EPN • 0 retiros hoy</span>
</div>
</div>
<span class="font-label-sm text-[10px] bg-tertiary-fixed text-on-tertiary-fixed px-1.5 py-0.5 rounded font-bold">Inmediato</span>
</label>
<label class="collector-option flex items-center justify-between p-3 rounded-xl bg-surface-container-low cursor-pointer transition-all hover:bg-surface-container">
<div class="flex items-center gap-3">
<input class="accent-primary-container w-4 h-4" name="collector" type="radio" value="Mateo Sebastián Proaño">
<div class="flex flex-col">
<span class="font-label-lg text-label-lg text-on-surface font-bold">Mateo Proaño</span>
<span class="font-body-sm text-body-sm text-on-surface-variant">A pie Campus Central • 1 retiro hoy</span>
</div>
</div>
<span class="font-label-sm text-[10px] bg-surface-container-high text-on-surface-variant px-1.5 py-0.5 rounded font-bold">Turno Tarde</span>
</label>
</div>
</div>
<div class="flex flex-col gap-1.5 pt-2">
<button class="w-full h-12 bg-primary-container text-on-primary rounded-xl font-label-lg text-label-lg font-bold flex items-center justify-center gap-2 shadow-sm active:scale-98 transition-all hover:bg-primary" id="confirmAssignBtn">
<span class="material-symbols-outlined text-[20px]">assignment_turned_in</span>
<span class="">Confirmar Asignación &amp; Notificar</span>
</button>
<button class="w-full h-10 text-on-surface-variant font-label-md text-label-md hover:text-primary transition-colors" id="cancelModalBtn">
          Cancelar
        </button>
</div>
</div>
</div>
<div class="fixed bottom-20 left-1/2 -translate-x-1/2 z-50 bg-primary-container text-on-primary px-4 py-2.5 rounded-full shadow-lg flex items-center gap-2 transform translate-y-16 opacity-0 transition-all duration-300 pointer-events-none" id="toastNotification">
<span class="material-symbols-outlined text-[18px] text-tertiary-fixed" id="toastIcon">check_circle</span>
<span class="font-label-md text-label-md" id="toastText">Asignación realizada con éxito</span>
</div>
</div>
<script>
  (function() {
    const searchInput = document.getElementById('searchInput');
    const clearSearchBtn = document.getElementById('clearSearchBtn');
    const statusPills = document.querySelectorAll('.status-pill');
    const campaignChips = document.querySelectorAll('.campaign-chip');
    const donationCards = document.querySelectorAll('.donation-card');
    const emptyState = document.getElementById('emptyState');
    const resetFiltersBtn = document.getElementById('resetFiltersBtn');
    const quickPendingBtn = document.getElementById('quick-filter-pending-btn');
    const activeCountLabel = document.getElementById('activeCountLabel');

    const assignModal = document.getElementById('assignModal');
    const closeModalBtn = document.getElementById('closeModalBtn');
    const cancelModalBtn = document.getElementById('cancelModalBtn');
    const confirmAssignBtn = document.getElementById('confirmAssignBtn');
    const toast = document.getElementById('toastNotification');
    const toastText = document.getElementById('toastText');

    let currentStatus = 'all';
    let currentCampaign = 'all';
    let searchQuery = '';

    function showToast(message, icon = 'check_circle') {
      toastText.textContent = message;
      document.getElementById('toastIcon').textContent = icon;
      toast.classList.remove('translate-y-16', 'opacity-0');
      toast.classList.add('translate-y-0', 'opacity-100');
      setTimeout(() => {
        toast.classList.add('translate-y-16', 'opacity-0');
        toast.classList.remove('translate-y-0', 'opacity-100');
      }, 3000);
    }

    function filterCards() {
      let visibleCount = 0;

      donationCards.forEach(card => {
        const cardStatus = card.getAttribute('data-status');
        const cardCampaign = card.getAttribute('data-campaign');
        const cardText = card.textContent.toLowerCase();

        const matchesStatus = (currentStatus === 'all') || (cardStatus === currentStatus);
        const matchesCampaign = (currentCampaign === 'all') || (cardCampaign === currentCampaign);
        const matchesSearch = !searchQuery || cardText.includes(searchQuery);

        if (matchesStatus && matchesCampaign && matchesSearch) {
          card.classList.remove('hidden');
          visibleCount++;
        } else {
          card.classList.add('hidden');
        }
      });

      if (visibleCount === 0) {
        emptyState.classList.remove('hidden');
        emptyState.classList.add('flex');
      } else {
        emptyState.classList.add('hidden');
        emptyState.classList.remove('flex');
      }

      activeCountLabel.textContent = visibleCount + (visibleCount === 1 ? ' registro' : ' registros');
    }

    searchInput.addEventListener('input', (e) => {
      searchQuery = e.target.value.trim().toLowerCase();
      if (searchQuery.length > 0) {
        clearSearchBtn.classList.remove('hidden');
      } else {
        clearSearchBtn.classList.add('hidden');
      }
      filterCards();
    });

    clearSearchBtn.addEventListener('click', () => {
      searchInput.value = '';
      searchQuery = '';
      clearSearchBtn.classList.add('hidden');
      filterCards();
      searchInput.focus();
    });

    statusPills.forEach(pill => {
      pill.addEventListener('click', () => {
        statusPills.forEach(p => {
          p.classList.remove('bg-primary-container', 'text-on-primary');
          p.classList.add('bg-surface-container-lowest', 'text-on-surface-variant');
        });
        pill.classList.remove('bg-surface-container-lowest', 'text-on-surface-variant');
        pill.classList.add('bg-primary-container', 'text-on-primary');
        currentStatus = pill.getAttribute('data-status');
        filterCards();
      });
    });

    campaignChips.forEach(chip => {
      chip.addEventListener('click', () => {
        campaignChips.forEach(c => {
          c.classList.remove('bg-primary-container', 'text-on-primary');
          c.classList.add('bg-surface-container-lowest', 'text-on-surface-variant');
        });
        chip.classList.remove('bg-surface-container-lowest', 'text-on-surface-variant');
        chip.classList.add('bg-primary-container', 'text-on-primary');
        currentCampaign = chip.getAttribute('data-campaign');
        filterCards();
      });
    });

    quickPendingBtn.addEventListener('click', () => {
      const pendingPill = document.querySelector('.status-pill[data-status="pendiente"]');
      if (pendingPill) {
        pendingPill.click();
      }
    });

    resetFiltersBtn.addEventListener('click', () => {
      const allStatus = document.querySelector('.status-pill[data-status="all"]');
      const allCamp = document.querySelector('.campaign-chip[data-campaign="all"]');
      searchInput.value = '';
      searchQuery = '';
      clearSearchBtn.classList.add('hidden');
      if (allStatus) allStatus.click();
      if (allCamp) allCamp.click();
    });

    function openModal(id, title) {
      document.getElementById('modalDonationTitle').textContent = id;
      if (title) document.getElementById('modalDonationItems').textContent = title;
      assignModal.classList.remove('hidden');
      setTimeout(() => {
        assignModal.classList.remove('opacity-0');
        const dialog = assignModal.querySelector('div');
        dialog.classList.remove('translate-y-full');
      }, 10);
    }

    function closeModal() {
      assignModal.classList.add('opacity-0');
      const dialog = assignModal.querySelector('div');
      dialog.classList.add('translate-y-full');
      setTimeout(() => {
        assignModal.classList.add('hidden');
      }, 200);
    }

    closeModalBtn.addEventListener('click', closeModal);
    cancelModalBtn.addEventListener('click', closeModal);

    document.querySelectorAll('.assign-collector-btn').forEach(btn => {
      btn.addEventListener('click', (e) => {
        const card = e.target.closest('.donation-card');
        const id = card.getAttribute('data-donation-id');
        const title = card.querySelector('h2').textContent;
        openModal(id, title);
      });
    });

    document.querySelectorAll('.reassign-btn').forEach(btn => {
      btn.addEventListener('click', (e) => {
        const card = e.target.closest('.donation-card');
        const id = card.getAttribute('data-donation-id');
        const title = card.querySelector('h2').textContent;
        openModal(id + ' (Reasignación)', title);
      });
    });

    confirmAssignBtn.addEventListener('click', () => {
      const selectedCollector = document.querySelector('input[name="collector"]:checked')?.value || 'Recolector Autorizado';
      closeModal();
      showToast('Recolector ' + selectedCollector + ' asignado exitosamente');
    });

    document.querySelectorAll('.view-detail-btn').forEach(btn => {
      btn.addEventListener('click', (e) => {
        const card = e.target.closest('.donation-card');
        const id = card.getAttribute('data-donation-id');
        showToast('Abriendo expediente ' + id, 'info');
      });
    });

    document.querySelectorAll('.track-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        showToast('Telemetría en tiempo real: Móvil 04 en Av. Ladrón de Guevara', 'near_me');
      });
    });
  })();
</script></main><nav class="fixed bottom-0 inset-x-0 z-50 pb-safe bg-surface/90 backdrop-blur-xl shadow-[0_-2px_12px_rgba(11,37,69,0.06)]" data-active-classes="text-primary-container font-semibold [&amp;_span.material-symbols-outlined]:fill-1 [&amp;_.indicator]:opacity-100"><div class="flex items-center justify-around h-16 px-2"><a class="relative flex flex-col items-center justify-center gap-0.5 min-w-[56px] min-h-[44px] px-2 py-1 text-on-surface-variant transition-colors group" data-path="campanas" href="#"><span class="indicator absolute top-0 w-8 h-1 rounded-full bg-primary-container opacity-0 transition-opacity"></span><span class="material-symbols-outlined text-[22px]">campaign</span><span class="font-label-sm text-label-sm">Campañas</span></a><a aria-current="page" class="relative flex flex-col items-center justify-center gap-0.5 min-w-[56px] min-h-[44px] px-2 py-1 transition-colors group text-primary-container font-semibold [&amp;_span.material-symbols-outlined]:fill-1 [&amp;_.indicator]:opacity-100" data-path="donaciones" href="#"><span class="indicator absolute top-0 w-8 h-1 rounded-full bg-primary-container opacity-0 transition-opacity"></span><span class="material-symbols-outlined text-[22px]">volunteer_activism</span><span class="font-label-sm text-label-sm">Donaciones</span></a><a class="relative flex flex-col items-center justify-center gap-0.5 min-w-[56px] min-h-[44px] px-2 py-1 text-on-surface-variant transition-colors group" data-path="escanear-qr" href="#"><span class="indicator absolute top-0 w-8 h-1 rounded-full bg-primary-container opacity-0 transition-opacity"></span><div class="w-9 h-9 rounded-full bg-primary-container flex items-center justify-center text-on-primary shadow-sm -mt-2 mb-0.5"><span class="material-symbols-outlined text-[20px]">qr_code_scanner</span></div><span class="font-label-sm text-label-sm text-primary-container font-semibold">Escanear</span></a><a class="relative flex flex-col items-center justify-center gap-0.5 min-w-[56px] min-h-[44px] px-2 py-1 text-on-surface-variant transition-colors group" data-path="perfil-usuarios" href="#"><span class="indicator absolute top-0 w-8 h-1 rounded-full bg-primary-container opacity-0 transition-opacity"></span><span class="material-symbols-outlined text-[22px]">group</span><span class="font-label-sm text-label-sm">Usuarios</span></a></div></nav>

</body></html>