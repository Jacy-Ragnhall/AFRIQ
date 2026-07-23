import '../../domain/models/exam_track.dart';
import '../../domain/models/past_paper.dart';

/// Demonstration past papers, held in memory.
///
/// The real bank will be admin-curated and served from Supabase. This exists
/// so the browsing, practice and review flows can be built and judged now,
/// against content shaped like the real thing — GCE Paper 1 style multiple
/// choice, and concours-style questions for ENS, ENAM and FMSB.
///
/// Everything here is flagged `isDemo: true` and labelled in the UI. It is
/// written to be *plausible and correct*, not copied from any actual paper.
abstract final class PastPaperSeed {
  static List<PastPaper> get papers => _papers;

  /// Questions for one paper, in printed order.
  static List<PastPaperQuestion> questionsFor(String paperId) =>
      _questions.where((q) => q.paperId == paperId).toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  static int questionCountFor(String paperId) =>
      _questions.where((q) => q.paperId == paperId).length;

  /// Distinct subjects available, for the filter bar.
  static List<String> get subjects {
    final set = _papers.map((p) => p.subject).toSet().toList()..sort();
    return set;
  }

  static final List<PastPaper> _papers = [
    const PastPaper(
      id: 'demo-bio-2023-p1',
      examTrack: ExamTrack.gceOrdinary,
      subject: 'Biology',
      year: 2023,
      paperNumber: 1,
      questionCount: 5,
      isDemo: true,
    ),
    const PastPaper(
      id: 'demo-chem-2022-p1',
      examTrack: ExamTrack.gceOrdinary,
      subject: 'Chemistry',
      year: 2022,
      paperNumber: 1,
      questionCount: 4,
      isDemo: true,
    ),
    const PastPaper(
      id: 'demo-maths-2023-p1',
      examTrack: ExamTrack.gceAdvanced,
      subject: 'Mathematics',
      year: 2023,
      paperNumber: 1,
      questionCount: 4,
      isDemo: true,
    ),
    const PastPaper(
      id: 'demo-phys-2023-p1',
      examTrack: ExamTrack.gceAdvanced,
      subject: 'Physics',
      year: 2023,
      paperNumber: 1,
      questionCount: 4,
      isDemo: true,
    ),
    const PastPaper(
      id: 'demo-ens-gk-2023',
      examTrack: ExamTrack.ens,
      subject: 'General Knowledge',
      year: 2023,
      paperNumber: 1,
      questionCount: 5,
      isDemo: true,
    ),
    const PastPaper(
      id: 'demo-enam-gk-2022',
      examTrack: ExamTrack.enam,
      subject: 'Cameroon Institutions',
      year: 2022,
      paperNumber: 1,
      questionCount: 4,
      isDemo: true,
    ),
    const PastPaper(
      id: 'demo-fmsb-bio-2023',
      examTrack: ExamTrack.medicine,
      subject: 'Human Biology',
      year: 2023,
      paperNumber: 1,
      questionCount: 4,
      isDemo: true,
    ),
  ];

  static final List<PastPaperQuestion> _questions = [
    // --- GCE O/L Biology 2023 Paper 1 ---------------------------------
    const PastPaperQuestion(
      id: 'q-bio-1',
      paperId: 'demo-bio-2023-p1',
      number: 1,
      prompt: 'Which structure in a plant cell is the site of photosynthesis?',
      options: ['Mitochondrion', 'Chloroplast', 'Ribosome', 'Nucleus'],
      correctIndex: 1,
      explanation:
          'Chloroplasts contain chlorophyll, which absorbs light energy. '
          'Mitochondria release energy through respiration — the opposite '
          'process, and the most common confusion in this topic.',
    ),
    const PastPaperQuestion(
      id: 'q-bio-2',
      paperId: 'demo-bio-2023-p1',
      number: 2,
      prompt: 'Which blood vessel carries deoxygenated blood from the heart '
          'to the lungs?',
      options: [
        'Pulmonary vein',
        'Aorta',
        'Pulmonary artery',
        'Vena cava',
      ],
      correctIndex: 2,
      explanation:
          'The pulmonary artery is the one artery carrying deoxygenated '
          'blood. Arteries carry blood away from the heart — that is what '
          'defines them, not the oxygen they carry.',
    ),
    const PastPaperQuestion(
      id: 'q-bio-3',
      paperId: 'demo-bio-2023-p1',
      number: 3,
      prompt: 'What is the function of the xylem in a flowering plant?',
      options: [
        'Transport of water and mineral salts',
        'Transport of manufactured food',
        'Support of the leaf blade only',
        'Storage of starch',
      ],
      correctIndex: 0,
      explanation:
          'Xylem carries water and dissolved minerals upward from the roots. '
          'Phloem carries manufactured food, and the two are frequently '
          'swapped in answers.',
    ),
    const PastPaperQuestion(
      id: 'q-bio-4',
      paperId: 'demo-bio-2023-p1',
      number: 4,
      prompt: 'A person with blood group O can donate blood safely to which '
          'groups?',
      options: ['O only', 'A and B only', 'AB only', 'All groups'],
      correctIndex: 3,
      explanation:
          'Group O red cells carry neither A nor B antigens, so they are not '
          'attacked by the recipient\'s antibodies. This makes O the '
          'universal donor — but the universal *recipient* is AB.',
    ),
    const PastPaperQuestion(
      id: 'q-bio-5',
      paperId: 'demo-bio-2023-p1',
      number: 5,
      prompt: 'Which process describes the movement of water molecules from a '
          'dilute to a concentrated solution through a partially permeable '
          'membrane?',
      options: ['Diffusion', 'Osmosis', 'Active transport', 'Transpiration'],
      correctIndex: 1,
      explanation:
          'Osmosis is specifically the movement of water across a partially '
          'permeable membrane. Diffusion is the general term for any '
          'particle, so it is too broad to be the best answer here.',
    ),

    // --- GCE O/L Chemistry 2022 Paper 1 -------------------------------
    const PastPaperQuestion(
      id: 'q-chem-1',
      paperId: 'demo-chem-2022-p1',
      number: 1,
      prompt: 'What is the pH of a neutral solution at 25 degrees Celsius?',
      options: ['0', '7', '10', '14'],
      correctIndex: 1,
      explanation:
          'At 25 degrees Celsius a neutral solution has equal concentrations '
          'of hydrogen and hydroxide ions, giving pH 7. Below 7 is acidic, '
          'above 7 is alkaline.',
    ),
    const PastPaperQuestion(
      id: 'q-chem-2',
      paperId: 'demo-chem-2022-p1',
      number: 2,
      prompt: 'How many electrons are in the outermost shell of a chlorine '
          'atom?',
      options: ['5', '6', '7', '8'],
      correctIndex: 2,
      explanation:
          'Chlorine has atomic number 17, giving the arrangement 2, 8, 7. '
          'Seven outer electrons explain why it gains one electron to form a '
          'chloride ion with a single negative charge.',
    ),
    const PastPaperQuestion(
      id: 'q-chem-3',
      paperId: 'demo-chem-2022-p1',
      number: 3,
      prompt: 'Which gas is produced when a dilute acid reacts with a '
          'carbonate?',
      options: ['Hydrogen', 'Oxygen', 'Carbon dioxide', 'Chlorine'],
      correctIndex: 2,
      explanation:
          'Acid plus carbonate gives a salt, water and carbon dioxide. The '
          'gas turns limewater milky, which is the standard test. Hydrogen '
          'is produced with a metal, not a carbonate.',
    ),
    const PastPaperQuestion(
      id: 'q-chem-4',
      paperId: 'demo-chem-2022-p1',
      number: 4,
      prompt: 'What type of bonding holds sodium chloride together?',
      options: ['Ionic', 'Covalent', 'Metallic', 'Hydrogen'],
      correctIndex: 0,
      explanation:
          'Sodium transfers an electron to chlorine, producing oppositely '
          'charged ions held by electrostatic attraction. That transfer is '
          'what makes it ionic rather than covalent sharing.',
    ),

    // --- GCE A/L Mathematics 2023 Paper 1 -----------------------------
    const PastPaperQuestion(
      id: 'q-math-1',
      paperId: 'demo-maths-2023-p1',
      number: 1,
      prompt: 'What is the derivative of f of x equals x cubed with respect '
          'to x?',
      options: ['3x squared', 'x squared', '3x', 'x to the power 4 over 4'],
      correctIndex: 0,
      explanation:
          'Applying the power rule, the exponent multiplies down and reduces '
          'by one, giving 3x squared. The last option is the integral, not '
          'the derivative.',
    ),
    const PastPaperQuestion(
      id: 'q-math-2',
      paperId: 'demo-maths-2023-p1',
      number: 2,
      prompt: 'If the roots of a quadratic equation are equal, what is true '
          'of the discriminant?',
      options: [
        'It is greater than zero',
        'It is equal to zero',
        'It is less than zero',
        'It cannot be determined',
      ],
      correctIndex: 1,
      explanation:
          'Equal roots mean the curve touches the x-axis exactly once, which '
          'happens when b squared minus 4ac is zero. A positive discriminant '
          'gives two distinct roots, a negative one gives none that are real.',
    ),
    const PastPaperQuestion(
      id: 'q-math-3',
      paperId: 'demo-maths-2023-p1',
      number: 3,
      prompt: 'What is the sum of the first n terms of an arithmetic '
          'progression with first term a and common difference d?',
      options: [
        'n over 2 times, 2a plus n minus 1 times d',
        'a times r to the power n minus 1',
        'n times a plus d',
        'a plus n minus 1 times d',
      ],
      correctIndex: 0,
      explanation:
          'The last option is the nth *term*, not the sum — the most common '
          'slip in this question. The second option belongs to a geometric '
          'progression.',
    ),
    const PastPaperQuestion(
      id: 'q-math-4',
      paperId: 'demo-maths-2023-p1',
      number: 4,
      prompt: 'What is the value of log to base 10 of 1000?',
      options: ['1', '2', '3', '10'],
      correctIndex: 2,
      explanation:
          'The logarithm asks what power of 10 gives 1000. Since 10 cubed is '
          '1000, the answer is 3.',
    ),

    // --- GCE A/L Physics 2023 Paper 1 ---------------------------------
    const PastPaperQuestion(
      id: 'q-phys-1',
      paperId: 'demo-phys-2023-p1',
      number: 1,
      prompt: 'What is the SI unit of electrical resistance?',
      options: ['Volt', 'Ampere', 'Ohm', 'Watt'],
      correctIndex: 2,
      explanation:
          'Resistance is measured in ohms. Volts measure potential '
          'difference, amperes measure current, and watts measure power.',
    ),
    const PastPaperQuestion(
      id: 'q-phys-2',
      paperId: 'demo-phys-2023-p1',
      number: 2,
      prompt: 'A body moves with constant velocity. What is the net force '
          'acting on it?',
      options: [
        'Zero',
        'Equal to its weight',
        'Increasing steadily',
        'Equal to mass times velocity',
      ],
      correctIndex: 0,
      explanation:
          'Constant velocity means zero acceleration, so by Newton\'s second '
          'law the net force is zero. Motion does not require a force — only '
          'a *change* in motion does.',
    ),
    const PastPaperQuestion(
      id: 'q-phys-3',
      paperId: 'demo-phys-2023-p1',
      number: 3,
      prompt: 'Which quantity is a vector?',
      options: ['Speed', 'Distance', 'Displacement', 'Mass'],
      correctIndex: 2,
      explanation:
          'Displacement has both magnitude and direction. Distance and speed '
          'are its scalar counterparts, which is exactly the distinction '
          'being tested.',
    ),
    const PastPaperQuestion(
      id: 'q-phys-4',
      paperId: 'demo-phys-2023-p1',
      number: 4,
      prompt: 'What happens to the resistance of a pure metallic conductor as '
          'its temperature rises?',
      options: [
        'It decreases',
        'It increases',
        'It stays constant',
        'It falls to zero',
      ],
      correctIndex: 1,
      explanation:
          'Hotter metal ions vibrate more, obstructing electron flow, so '
          'resistance rises. Semiconductors behave the opposite way, which is '
          'why the question specifies a metal.',
    ),

    // --- ENS General Knowledge 2023 -----------------------------------
    const PastPaperQuestion(
      id: 'q-ens-1',
      paperId: 'demo-ens-gk-2023',
      number: 1,
      prompt: 'How many regions does Cameroon have?',
      options: ['8', '10', '12', '14'],
      correctIndex: 1,
      explanation:
          'Cameroon has ten regions. They were reorganised from the former '
          'provinces in 2008.',
    ),
    const PastPaperQuestion(
      id: 'q-ens-2',
      paperId: 'demo-ens-gk-2023',
      number: 2,
      prompt: 'Which mountain is the highest peak in West Africa?',
      options: [
        'Mount Cameroon',
        'Mount Kilimanjaro',
        'Mount Kenya',
        'Mount Elgon',
      ],
      correctIndex: 0,
      explanation:
          'Mount Cameroon, an active volcano in the South West Region, is '
          'the highest peak in West Africa. The other three are in East '
          'Africa.',
    ),
    const PastPaperQuestion(
      id: 'q-ens-3',
      paperId: 'demo-ens-gk-2023',
      number: 3,
      prompt: 'What are the two official languages of Cameroon?',
      options: [
        'English and German',
        'French and Spanish',
        'English and French',
        'French and Portuguese',
      ],
      correctIndex: 2,
      explanation:
          'English and French are both official, a legacy of the British and '
          'French administration of the territory after German rule.',
    ),
    const PastPaperQuestion(
      id: 'q-ens-4',
      paperId: 'demo-ens-gk-2023',
      number: 4,
      prompt: 'In which year did British Southern Cameroons join the Republic '
          'of Cameroon following the plebiscite?',
      options: ['1960', '1961', '1972', '1984'],
      correctIndex: 1,
      explanation:
          'The plebiscite was held in February 1961 and reunification '
          'followed in October. 1960 is the independence of French Cameroun, '
          'and 1972 is the move to a united republic.',
    ),
    const PastPaperQuestion(
      id: 'q-ens-5',
      paperId: 'demo-ens-gk-2023',
      number: 5,
      prompt: 'Which river is the longest in Cameroon?',
      options: ['Wouri', 'Sanaga', 'Benue', 'Nyong'],
      correctIndex: 1,
      explanation:
          'The Sanaga is Cameroon\'s longest river and its most important for '
          'hydroelectric power, notably at Edea.',
    ),

    // --- ENAM Cameroon Institutions 2022 ------------------------------
    const PastPaperQuestion(
      id: 'q-enam-1',
      paperId: 'demo-enam-gk-2022',
      number: 1,
      prompt: 'Which organ of state is responsible for enacting laws in '
          'Cameroon?',
      options: [
        'The Judiciary',
        'The Parliament',
        'The Constitutional Council',
        'The Economic and Social Council',
      ],
      correctIndex: 1,
      explanation:
          'Parliament — the National Assembly together with the Senate — '
          'enacts legislation. The Constitutional Council rules on '
          'constitutionality but does not make law.',
    ),
    const PastPaperQuestion(
      id: 'q-enam-2',
      paperId: 'demo-enam-gk-2022',
      number: 2,
      prompt: 'How many houses make up the Cameroonian Parliament?',
      options: ['One', 'Two', 'Three', 'Four'],
      correctIndex: 1,
      explanation:
          'Parliament is bicameral: the National Assembly and the Senate. '
          'The Senate was established by the 1996 constitution and seated in '
          '2013.',
    ),
    const PastPaperQuestion(
      id: 'q-enam-3',
      paperId: 'demo-enam-gk-2022',
      number: 3,
      prompt: 'What is the term of office of the President of the Republic of '
          'Cameroon?',
      options: ['4 years', '5 years', '7 years', '10 years'],
      correctIndex: 2,
      explanation:
          'The presidential term is seven years, as set by the constitution '
          'following the 2008 revision.',
    ),
    const PastPaperQuestion(
      id: 'q-enam-4',
      paperId: 'demo-enam-gk-2022',
      number: 4,
      prompt: 'Which body advises on the constitutionality of laws in '
          'Cameroon?',
      options: [
        'The Supreme Court',
        'The Constitutional Council',
        'The National Assembly',
        'The Court of Appeal',
      ],
      correctIndex: 1,
      explanation:
          'The Constitutional Council rules on the constitutionality of laws '
          'and on electoral disputes. The Supreme Court sits at the top of '
          'the ordinary court system, which is a different function.',
    ),

    // --- FMSB Human Biology 2023 --------------------------------------
    const PastPaperQuestion(
      id: 'q-fmsb-1',
      paperId: 'demo-fmsb-bio-2023',
      number: 1,
      prompt: 'Which organ produces insulin?',
      options: ['Liver', 'Pancreas', 'Kidney', 'Spleen'],
      correctIndex: 1,
      explanation:
          'Insulin is secreted by beta cells in the islets of Langerhans in '
          'the pancreas. The liver responds to insulin by storing glucose, '
          'but does not produce it.',
    ),
    const PastPaperQuestion(
      id: 'q-fmsb-2',
      paperId: 'demo-fmsb-bio-2023',
      number: 2,
      prompt: 'What is the normal number of chromosomes in a human somatic '
          'cell?',
      options: ['23', '44', '46', '48'],
      correctIndex: 2,
      explanation:
          'Somatic cells are diploid with 46 chromosomes, or 23 pairs. '
          'Gametes are haploid with 23 — the distinction the question is '
          'testing.',
    ),
    const PastPaperQuestion(
      id: 'q-fmsb-3',
      paperId: 'demo-fmsb-bio-2023',
      number: 3,
      prompt: 'Which part of the nephron is the main site of selective '
          'reabsorption?',
      options: [
        'Bowman\'s capsule',
        'Proximal convoluted tubule',
        'Collecting duct',
        'Loop of Henle',
      ],
      correctIndex: 1,
      explanation:
          'Most selective reabsorption of glucose, amino acids and salts '
          'happens in the proximal convoluted tubule. The loop of Henle '
          'concentrates the filtrate, a related but distinct role.',
    ),
    const PastPaperQuestion(
      id: 'q-fmsb-4',
      paperId: 'demo-fmsb-bio-2023',
      number: 4,
      prompt: 'Which type of immunity is conferred by vaccination?',
      options: [
        'Natural passive',
        'Natural active',
        'Artificial passive',
        'Artificial active',
      ],
      correctIndex: 3,
      explanation:
          'A vaccine is artificial because it is deliberately administered, '
          'and active because the body makes its own antibodies. Passive '
          'immunity means receiving ready-made antibodies, as from an '
          'antiserum.',
    ),
  ];
}
