<style>
    :root {
        --af-nuit: #031A3A;
        --af-nuit-2: #05193B;
        --af-bleu: #0566D8;
        --af-marque: #0A7BFF;
        --af-fond: #F5F8FF;
        --af-texte: #05173A;
        --af-gris: #5B6B84;
        --af-bord: #E6ECF6;
    }
    body, .fi-body { font-family: 'Poppins', ui-sans-serif, system-ui, sans-serif !important; }
    .fi-body, .fi-layout { background: var(--af-fond) !important; }
    .fi-main-ctn { background: var(--af-fond) !important; }
    .fi-main { max-width: 80rem; }

    /* Barre latérale bleu nuit */
    .fi-sidebar { background: var(--af-nuit-2) !important; border: 0 !important; box-shadow: none !important; }
    .fi-sidebar-header { background: transparent !important; box-shadow: none !important; border: 0 !important; padding: 1.6rem 1.5rem .8rem !important; }
    .fi-sidebar-nav { padding: 1rem 1rem !important; }
    .fi-sidebar-item-btn { color: #fff !important; border-radius: .85rem !important; padding: .85rem 1rem !important; font-weight: 400; }
    .fi-sidebar-item-btn:hover { background: rgba(255, 255, 255, .08) !important; }
    .fi-sidebar-item-label, .fi-sidebar-item-icon { color: #fff !important; }
    .fi-sidebar-item-icon { display: none !important; }
    .fi-sidebar-item.fi-active > .fi-sidebar-item-btn { background: var(--af-marque) !important; }
    .fi-sidebar-item.fi-active .fi-sidebar-item-label { font-weight: 700 !important; }
    .fi-sidebar-footer { border-color: rgba(255, 255, 255, .12) !important; }
    .fi-sidebar .fi-user-menu-trigger, .fi-sidebar .fi-user-menu * { color: #fff !important; }

    .af-logo { display: flex; align-items: baseline; gap: .5rem; color: #fff; }
    .af-logo svg { align-self: center; }
    .af-logo-nom { font-size: 1.7rem; font-weight: 700; letter-spacing: -.02em; line-height: 1; }
    .af-logo-nom b { color: var(--af-marque); }
    .af-logo-admin { font-size: .8rem; color: #BFD3F2; }

    /* En-têtes de page */
    .fi-header-heading { color: var(--af-texte) !important; font-weight: 700 !important; font-size: 2rem !important; }
    .fi-header-subheading { color: var(--af-gris) !important; }

    /* Cartes */
    .fi-section, .fi-ta-ctn, .fi-wi-stats-overview-stat, .af-carte {
        background: #fff !important; border: 0 !important; border-radius: 1.3rem !important;
        box-shadow: 0 2px 14px rgba(11, 42, 91, .08) !important;
    }
    .fi-wi-stats-overview-stat { padding: 1.2rem 1.4rem !important; }
    .fi-wi-stats-overview-stat-label { color: var(--af-gris) !important; font-weight: 400 !important; }
    .fi-wi-stats-overview-stat-value { color: var(--af-texte) !important; font-weight: 700 !important; font-size: 2rem !important; }

    /* Onglets en pastilles */
    .fi-tabs { margin-inline: 0 !important; justify-content: flex-start !important; background: transparent !important; box-shadow: none !important; border: 0 !important; gap: .5rem; padding: 0 !important; }
    .fi-tabs-item { border-radius: 999px !important; background: #fff !important; border: 1px solid #CBD5E8 !important; padding: .5rem 1.1rem !important; }
    .fi-tabs-item .fi-tabs-item-label { color: var(--af-texte) !important; font-weight: 600 !important; }
    .fi-tabs-item.fi-active { background: var(--af-nuit) !important; border-color: var(--af-nuit) !important; }
    .fi-tabs-item.fi-active .fi-tabs-item-label { color: #fff !important; }

    /* Tableau */
    .fi-ta-header-cell { color: var(--af-gris) !important; font-weight: 400 !important; font-size: .85rem !important; text-transform: none !important; background: #fff !important; }
    .fi-ta-row { border-color: var(--af-bord) !important; }
    .fi-ta-text-item { color: var(--af-texte); }
    .fi-ta-record-actions .fi-link { color: var(--af-bleu) !important; font-weight: 400; }
    .fi-badge { border-radius: 999px !important; font-weight: 700 !important; }

    /* Boutons */
    .fi-btn.fi-color-primary:not(.fi-outlined) { background: var(--af-bleu) !important; border-radius: .9rem !important; font-weight: 700 !important; }

    /* Cartes personnalisées */
    .af-pill { display: inline-block; background: #DCE9FD; color: #1E40AF; font-weight: 700; font-size: .8rem; padding: .3rem .8rem; border-radius: 999px; }
    .af-pill-fixe { position: absolute; top: 1.4rem; right: 2rem; }
    .af-grille-4 { display: grid; grid-template-columns: repeat(4, 1fr); gap: 1rem; margin-bottom: 1rem; }
    .af-grille-3 { display: grid; grid-template-columns: repeat(3, 1fr); gap: 1rem; margin-bottom: 1.5rem; }
    .af-grille-2 { display: grid; grid-template-columns: 2fr 1fr; gap: 1rem; margin-bottom: 1rem; }
    .af-carte { padding: 1.4rem 1.6rem; }
    .af-kpi-libelle { color: var(--af-gris); font-size: .9rem; }
    .af-kpi-valeur { color: var(--af-texte); font-size: 2rem; font-weight: 700; margin: .3rem 0; }
    .af-kpi-detail { color: #15803D; font-size: .85rem; }
    .af-titre-carte { color: var(--af-texte); font-weight: 700; font-size: 1.1rem; margin-bottom: 1.2rem; }
    .af-titre-section { color: var(--af-texte); font-weight: 700; font-size: 1.15rem; margin: 1.5rem 0 .8rem; }
    .af-barres { display: flex; align-items: flex-end; gap: 1rem; height: 14rem; }
    .af-barre-col { flex: 1; display: flex; flex-direction: column; justify-content: flex-end; height: 100%; }
    .af-barre { background: #BBD6FA; border-radius: .5rem .5rem 0 0; width: 100%; }
    .af-barre-vive { background: var(--af-marque); }
    .af-barre-label { color: var(--af-gris); font-size: .85rem; margin-top: .6rem; }
    .af-prog { margin-bottom: 1rem; }
    .af-prog-ligne { display: flex; justify-content: space-between; color: var(--af-texte); margin-bottom: .35rem; }
    .af-prog-piste { background: #DDE8FA; height: .5rem; border-radius: 999px; }
    .af-prog-plein { background: var(--af-marque); height: 100%; border-radius: 999px; }
    .af-ligne-fonction { display: flex; justify-content: space-between; padding: .9rem 0; border-top: 1px solid var(--af-bord); color: var(--af-texte); }
    .af-plan { display: flex; flex-direction: column; gap: .8rem; }
    .af-plan-populaire { box-shadow: 0 0 0 2px var(--af-marque), 0 2px 14px rgba(11, 42, 91, .08) !important; }
    .af-plan-tete { display: flex; justify-content: space-between; align-items: center; }
    .af-plan-nom { color: var(--af-texte); font-size: 1.4rem; font-weight: 700; }
    .af-plan-prix strong { color: var(--af-texte); font-size: 2rem; font-weight: 700; }
    .af-plan-prix span { color: var(--af-gris); font-size: .9rem; margin-left: .3rem; }
    .af-plan-lignes { list-style: none; padding: 0; margin: 0; color: var(--af-texte); line-height: 2; flex: 1; }
    .af-plan-action .fi-btn { width: 100%; justify-content: center; background: #fff !important; color: var(--af-bleu) !important; border: 1px solid var(--af-bleu) !important; box-shadow: none !important; border-radius: .9rem !important; padding: .8rem !important; }
    .af-plan-action-plein .fi-btn { background: var(--af-bleu) !important; color: #fff !important; }
    .af-tableau { padding: 0 !important; overflow: hidden; }
    .af-tableau table { width: 100%; border-collapse: collapse; }
    .af-tableau th { text-align: left; color: var(--af-gris); font-weight: 400; font-size: .85rem; padding: 1rem 1.3rem; }
    .af-tableau td { padding: 1rem 1.3rem; border-top: 1px solid var(--af-bord); color: var(--af-texte); }
    .af-badge { display: inline-block; font-size: .75rem; font-weight: 700; padding: .2rem .7rem; border-radius: 999px; }
    .af-badge-vert { background: #DCFCE7; color: #15803D; }
    .af-badge-bleu { background: #DCE9FD; color: #1E40AF; }
    .af-badge-jaune { background: #FEF0C7; color: #92400E; }
    .af-badge-rouge { background: #FEE2E2; color: #B91C1C; }
    .af-vide { text-align: center; color: var(--af-gris); }
    .af-lien-bas { color: var(--af-bleu); font-size: .9rem; margin-bottom: .5rem; }
    @media (max-width: 900px) { .af-grille-4, .af-grille-3, .af-grille-2 { grid-template-columns: 1fr; } .af-pill-fixe { position: static; } }
</style>
