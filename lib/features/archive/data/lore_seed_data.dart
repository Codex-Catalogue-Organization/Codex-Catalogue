import '../../../models/lore_entry.dart';

final kSeedRealms = <LoreEntry>[
  LoreEntry(
    id: 'seed_rlm_001',
    division: ArchiveDivision.realms,
    entryCode: 'RLM-0001',
    title: 'The Ashen Meridian',
    classification: 'Fractured',
    originOrDomain: 'Outer Veil · Layer III',
    summary:
        'A twilight horizon of suspended basalt arches where discarded memories condense into warm grey ash.',
    dossierContent:
        'Surveyors crossing the Ashen Meridian report that compasses spin toward whichever regret the traveler remembers most vividly.\n\n'
        'At intervals of roughly seven hours, the horizon fractures into vertical bronze seams. Objects dropped into the ash do not fall; instead they drift laterally until claimed by an unseen tide beneath the arches.\n\n'
        'The Puppeteer has restricted expedition windows to single-bell intervals, noting that prolonged exposure causes Seekers to recall events belonging to earlier scribes.',
    attributes: const {
      'Planar Stability': 'Unstable · Tidal Drift',
      'Governing Force': 'Residual Mnemonic Gravity',
      'Entry Vector': 'Obsidian Threshold (Cairo Sub-Vault)',
      'First Charted By': 'Cartographer Vespera',
    },
    isOfficialCanon: true,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 3, 14),
  ),
  LoreEntry(
    id: 'seed_rlm_002',
    division: ArchiveDivision.realms,
    entryCode: 'RLM-0002',
    title: 'The Glass Atrium of Alexandria',
    classification: 'Sealed',
    originOrDomain: 'Sub-Temporal Echo · Mediterranean',
    summary:
        'An intact mirror-image of the burned wing of the Great Library, preserved behind refractive salt walls.',
    dossierContent:
        'Unlike conventional ruins, the Glass Atrium exists only between dusk and the third watch of night within an acoustic pocket beneath modern Alexandria.\n\n'
        'Scrolls resting upon its cedar shelves remain legible until removed past the outer threshold, at which point ink dissolves into fine silica. Recovery teams must transcribe directly via Clairvoyance dictation.',
    attributes: const {
      'Planar Stability': 'Locked · Nocturnal Window',
      'Governing Force': 'Refractive Temporal Stasis',
      'Entry Vector': 'Submerged Cistern Archway',
      'First Charted By': 'Scribe Lyra-IV',
    },
    isOfficialCanon: true,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 2, 27),
  ),
  LoreEntry(
    id: 'seed_rlm_003',
    division: ArchiveDivision.realms,
    entryCode: 'RLM-0003',
    title: 'The Sunken Choir of Piraeus',
    classification: 'Abyssal',
    originOrDomain: 'Aegean Trench · Depth IV',
    summary:
        'A flooded amphitheater whose marble tiers resonate with spoken vows from ships lost across centuries.',
    dossierContent:
        'Hydrophone probes lowered below four hundred fathoms recorded synchronized chanting in Attic Greek, Latin, and an unidentified pre-Bronze cadence.\n\n'
        'Divers who approach the orchestra ring report pressure equalization without apparatus, though every spoken word leaves a faint phosphorescent trail that lingers for minutes.',
    attributes: const {
      'Planar Stability': 'Volatile · Acoustic Resonance',
      'Governing Force': 'Harmonic Abyssal Pressure',
      'Entry Vector': 'Piraeus Trench Bell',
      'First Charted By': 'Archivist Thalassa',
    },
    isOfficialCanon: false,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 1, 19),
  ),
];

final kSeedGroupsOfInterest = <LoreEntry>[
  LoreEntry(
    id: 'seed_goi_001',
    division: ArchiveDivision.groupsOfInterest,
    entryCode: 'GOI-0001',
    title: 'The Order of the Unblinking Thread',
    classification: 'Clandestine',
    originOrDomain: 'Mediterranean & Near East',
    summary:
        'A secretive guild of weavers and cipher-monks claiming to mend tears left when cursed relics are unearthed.',
    dossierContent:
        'First documented in twelfth-century palimpsests, the Order operates without centralized temples. Members identify one another through silver-threaded cuffs stitched inside ordinary garments.\n\n'
        'While rarely hostile to Codex Seekers, the Order routinely intercepts dangerous artifacts prior to cataloguing, arguing that public transcription accelerates planar erosion.',
    attributes: const {
      'Alignment': 'Neutral · Containment-Obsessed',
      'Influence Scope': 'Trans-Regional Networks',
      'Known Stronghold': 'Undisclosed (Suspected Rhodes)',
      'Dossier Scribe': 'Watcher Cassian',
    },
    isOfficialCanon: true,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 3, 21),
  ),
  LoreEntry(
    id: 'seed_goi_002',
    division: ArchiveDivision.groupsOfInterest,
    entryCode: 'GOI-0002',
    title: 'The Brass Consistory',
    classification: 'Hostile',
    originOrDomain: 'European Auction Circuits',
    summary:
        'An aristocratic syndicate that weaponizes and auctions minor anomalies to private industrial patrons.',
    dossierContent:
        'Founded by disgraced clockmakers and antiquarians in the late nineteenth century, the Brass Consistory treats anomalous relics as proprietary capital.\n\n'
        'Council intelligence confirms at least four artifacts currently marked Missing from the Grand Archive passed through Consistory ledgers under forged provenance seals.',
    attributes: const {
      'Alignment': 'Hostile · Mercenary Acquisitions',
      'Influence Scope': 'Global Black-Market Galleries',
      'Known Stronghold': 'Vienna Clockwork Exchange',
      'Dossier Scribe': 'Moderator Orlov',
    },
    isOfficialCanon: true,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 3, 2),
  ),
  LoreEntry(
    id: 'seed_goi_003',
    division: ArchiveDivision.groupsOfInterest,
    entryCode: 'GOI-0003',
    title: 'Keepers of the Salt Lantern',
    classification: 'Allied',
    originOrDomain: 'Red Sea & Nile Delta',
    summary:
        'Coastal archivists who maintain beacons that shield maritime trade routes from abyssal bleed-through.',
    dossierContent:
        'Descended from ancient lighthouse wardens, the Keepers share raw sightings and recovered flotsam logs with the Codex Catalogue under a centuries-old treaty.\n\n'
        'Their salt-glass lanterns emit a low-wavelength amber glow proven to dispel minor Veil apparitions within thirty paces.',
    attributes: const {
      'Alignment': 'Allied · Protective Wardens',
      'Influence Scope': 'Coastal Sanctuaries',
      'Known Stronghold': 'Pharos Outpost Seven',
      'Dossier Scribe': 'Seeker Miriam',
    },
    isOfficialCanon: false,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 2, 11),
  ),
];

final kSeedEntities = <LoreEntry>[
  LoreEntry(
    id: 'seed_ent_001',
    division: ArchiveDivision.entities,
    entryCode: 'ENT-0001',
    title: 'The Lantern-Bearer of Kemet',
    classification: 'Elusive',
    originOrDomain: 'Ashen Meridian / Nile Ruins',
    summary:
        'A tall robed silhouette carrying a swinging bronze censer that illuminates forgotten inscriptions.',
    dossierContent:
        'Sightings span nearly two millennia, yet no expedition has ever closed within ten paces of the Lantern-Bearer. Whenever pursued, the figure turns a corner that should not geometrically exist.\n\n'
        'In three verified encounters, lost Seekers reported the entity pausing beside buried tablets just long enough for their inscriptions to become readable before vanishing into warm dusk.',
    attributes: const {
      'Threat Class': 'Elusive · Non-Aggressor',
      'Manifestation': 'Humanoid Silhouette & Bronze Censer',
      'Containment Protocol': 'Observation Only; Do Not Pursue',
      'Witness Perspective': 'Expedition Team Aurelia',
    },
    isOfficialCanon: true,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 3, 18),
  ),
  LoreEntry(
    id: 'seed_ent_002',
    division: ArchiveDivision.entities,
    entryCode: 'ENT-0002',
    title: 'The Choir-Moth of Delphi',
    classification: 'Beneficial',
    originOrDomain: 'Mount Parnassus Fissures',
    summary:
        'Iridescent winged constructs whose wingbeats harmonize unstable cursed artifacts back into dormancy.',
    dossierContent:
        'Measuring roughly the span of an open ledger, Choir-Moths gather naturally around high-resonance relics.\n\n'
        'When kept inside cedar-lined reliquaries, a single specimen reduces ambient curse bleed by over sixty percent, though they refuse to survive outside volcanic limestone air.',
    attributes: const {
      'Threat Class': 'Beneficial · Symbiotic',
      'Manifestation': 'Bioluminescent Limestone-Winged Construct',
      'Containment Protocol': 'Cedar & Limestone Sanctuary Enclosure',
      'Witness Perspective': 'Archivist Nikias',
    },
    isOfficialCanon: true,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 2, 20),
  ),
  LoreEntry(
    id: 'seed_ent_003',
    division: ArchiveDivision.entities,
    entryCode: 'ENT-0003',
    title: 'The Ink-Drinker',
    classification: 'Hostile',
    originOrDomain: 'Sub-Vault Corridors & Unsealed Folios',
    summary:
        'A flat, shadow-thin parasite that consumes written history from physical parchment and human recall alike.',
    dossierContent:
        'Usually detected only when archived pages turn abruptly blank from the margins inward, the Ink-Drinker migrates across damp stone and unbound manuscripts.\n\n'
        'Seekers who touch an infected folio suffer temporary aphasia for names and dates. Standard salt-brass seals prevent migration between archive shelves.',
    attributes: const {
      'Threat Class': 'Hostile · Mnemonic Parasite',
      'Manifestation': 'Two-Dimensional Shadow Filament',
      'Containment Protocol': 'Salt-Brass Ward & Digital Mirroring',
      'Witness Perspective': 'Council Quarantine Log #19',
    },
    isOfficialCanon: false,
    isSeedEntry: true,
    updatedAt: DateTime(2026, 1, 30),
  ),
];

List<LoreEntry> seedEntriesForDivision(ArchiveDivision division) =>
    switch (division) {
      ArchiveDivision.artifacts => const [],
      ArchiveDivision.realms => kSeedRealms,
      ArchiveDivision.groupsOfInterest => kSeedGroupsOfInterest,
      ArchiveDivision.entities => kSeedEntities,
    };
