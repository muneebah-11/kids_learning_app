const STORAGE_KEY = 'kids_learning_admin_config_v2';
const FEEDBACK_KEY = 'kids_learning_admin_feedback_v2';
const CHILDREN_MAP_KEY = 'kids_learning_children_map_v1';
const ADMIN_OVERRIDE_IDS_KEY = 'kids_learning_admin_override_ids_v1';
const SECTIONS_COLLECTION = 'learning_sections';
const QUIZ_COLLECTION = 'quiz_items';
const ISLAMIC_COLLECTION = 'islamic_content';
const PROGRESS_COLLECTION = 'user_progress';

const DEFAULT_QUIZ_ITEMS = [
  {
    id: 'eng_q1_3_4',
    moduleId: 'english_abc',
    ageGroup: '3-4',
    subModule: 'learn_alphabets',
    itemType: 'quiz',
    starsReward: 5,
    order: 1,
    questionEn: 'Which letter is for Apple?',
    questionUr: 'سیب کس حرف سے آتا ہے؟',
    options: ['A', 'B', 'C'],
    correctAnswer: 'A',
    imagePath: '',
    isAdminItem: false
  },
  {
    id: 'eng_q1_4_5',
    moduleId: 'english_abc',
    ageGroup: '4-5',
    subModule: 'learn_alphabets',
    itemType: 'quiz',
    starsReward: 5,
    order: 2,
    questionEn: 'Which word starts with Apple?',
    questionUr: 'کون سا لفظ سیب سے شروع ہوتا ہے؟',
    options: ['Apple', 'Ball', 'Cat'],
    correctAnswer: 'Apple',
    imagePath: '',
    isAdminItem: false
  },
  {
    id: 'urdu_q1_3_4',
    moduleId: 'urdu_haroof',
    ageGroup: '3-4',
    subModule: 'learn_haroof',
    itemType: 'quiz',
    starsReward: 5,
    order: 3,
    questionEn: 'Which letter is Alif?',
    questionUr: 'ان میں سے الف کون سا ہے؟',
    options: ['ا', 'ب', 'پ'],
    correctAnswer: 'ا',
    imagePath: '',
    isAdminItem: false
  }
];

const DEFAULT_ISLAMIC_ITEMS = [
  {
    id: 'bismillah_1',
    category: 'Basic Duas',
    section: '3-4',
    grade: 'pg',
    arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    titleEn: 'In the name of Allah',
    titleUr: 'اللہ کے نام سے شروع',
    imagePath: 'assets/images/pg_eating.png',
    order: 1,
    isAdminItem: false
  }
];

const defaultConfig = {
  version: '1.0.0',
  lastUpdated: new Date().toISOString().slice(0, 10),
  rewards: { lessonCompleteStars: 10, quizCorrectStars: 5, dailyGoalMinutes: 45 },
  modules: [
    { id: 'english_abc', titleEn: 'English ABC', titleUr: 'انگریزی حروف', promptEn: 'A-Z Sounds & Words', promptUr: 'آوازیں اور الفاظ سیکھیں', enabled: true, order: 1 },
    { id: 'urdu_haroof', titleEn: 'Urdu Haroof', titleUr: 'اردو حروف', promptEn: 'Tracing', promptUr: 'حرف سنیں اور لکھیں', enabled: true, order: 2 },
    { id: 'numbers', titleEn: 'Numbers', titleUr: 'گنتی', promptEn: 'Math & Counting', promptUr: 'ریاضی اور گنتی', enabled: true, order: 3 },
    { id: 'body_parts', titleEn: 'Body Parts', titleUr: 'جسم کے حصے', promptEn: 'Learn Anatomy', promptUr: 'جسم کے حصے پہچانیں', enabled: true, order: 4 },
    { id: 'shapes_colors', titleEn: 'Shapes & Colors', titleUr: 'اشکال اور رنگ', promptEn: 'Rainbow Palette', promptUr: 'رنگ اور شکلیں پہچانیں', enabled: true, order: 5 },
    { id: 'islamic_learning', titleEn: 'Islamic Learning', titleUr: 'اسلامی تعلیم', promptEn: 'Bismillah, Dua & Kalma', promptUr: 'بسم اللہ، دعا اور کلمہ', enabled: true, order: 6 },
    { id: 'moral_stories', titleEn: 'Moral Stories', titleUr: 'اخلاقی کہانیاں', promptEn: 'Magical Tales & Audio', promptUr: 'دلچسپ کہانیاں سنیں', enabled: true, order: 7 }
  ],
  quizItems: DEFAULT_QUIZ_ITEMS.map((item, idx) => ({ ...item, order: item.order || idx + 1 })),
  islamicItems: DEFAULT_ISLAMIC_ITEMS.map((item, idx) => ({ ...item, order: item.order || idx + 1 })),
  progressRecords: [
    { name: 'ansa (ID #2)', ageGroup: '3-4 Years', stars: 25, lessons: 3, lastModule: 'english_abc', progressDate: new Date().toISOString().slice(0, 10), completedItems: [] }
  ]
};

const defaultFeedback = [
  {
    id: 1,
    user_email: 'teacher.sana@school.edu.pk',
    rating: 5,
    category: 'Sound',
    message: 'Urdu phonics voice is very clear for young learners!',
    created_at: '2026-12-10T10:15:00.000',
    synced_to_server: 0
  }
];

let childrenMap = JSON.parse(localStorage.getItem(CHILDREN_MAP_KEY)) || {
  '1': 'ali',
  '2': 'ansa',
  '3': 'ziml',
  '4': 'ahmad'
};

let adminOverrideIds = new Set(
  JSON.parse(localStorage.getItem(ADMIN_OVERRIDE_IDS_KEY) || '[]')
);

let _modularFsCache = null;

async function getModularFirestoreApi() {
  if (_modularFsCache) return _modularFsCache;
  if (window.fsModular) {
    _modularFsCache = window.fsModular;
    return _modularFsCache;
  }
  const mod = await import('https://www.gstatic.com/firebasejs/10.14.1/firebase-firestore.js');
  _modularFsCache = mod;
  return _modularFsCache;
}

function getFirestoreDb() {
  if (window.db) return window.db;
  if (window.firestoreDb) return window.firestoreDb;
  if (typeof firebase !== 'undefined' && firebase.apps && firebase.apps.length) {
    window.db = firebase.firestore();
    return window.db;
  }
  return null;
}

async function waitForFirestoreDb(maxWaitMs = 2500) {
  const start = Date.now();
  while (Date.now() - start < maxWaitMs) {
    const db = getFirestoreDb();
    if (db) return db;
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  return getFirestoreDb();
}

function saveAdminOverrideIds() {
  localStorage.setItem(ADMIN_OVERRIDE_IDS_KEY, JSON.stringify(Array.from(adminOverrideIds)));
}

function markAdminItemId(id) {
  if (!id) return;
  adminOverrideIds.add(String(id).trim());
  saveAdminOverrideIds();
}

function unmarkAdminItemId(id) {
  if (!id) return;
  adminOverrideIds.delete(String(id).trim());
  saveAdminOverrideIds();
}

function resolveChildLabel(cid, explicitName) {
  const cleanName = explicitName || (cid !== undefined ? childrenMap[String(cid)] : '');
  if (cleanName && cid !== undefined) return `${cleanName} (ID #${cid})`;
  if (cleanName) return String(cleanName);
  if (cid !== undefined) return `Child #${cid}`;
  return 'Learner';
}

function extractProgressDate(row) {
  const rawDate = String(row?.progressDate || row?.progress_date || '').trim();
  if (/^\d{4}-\d{2}-\d{2}$/.test(rawDate)) return rawDate;
  const isoSource = row?.updatedAt || row?.created_at || row?.createdAtLocal || '';
  if (isoSource) {
    const parsed = new Date(isoSource);
    if (!Number.isNaN(parsed.getTime())) {
      const y = parsed.getFullYear();
      const m = String(parsed.getMonth() + 1).padStart(2, '0');
      const d = String(parsed.getDate()).padStart(2, '0');
      return `${y}-${m}-${d}`;
    }
  }
  return new Date().toISOString().slice(0, 10);
}

function normalizeFeedbackItem(row, index) {
  const ratingNum = Math.min(5, Math.max(1, parseInt(row.rating ?? 5, 10) || 5));
  const syncedVal = (row.synced_to_server === 1 || row.synced_to_server === true || row.status === 'Applied') ? 1 : 0;
  return {
    id: row.id ?? `fb_${index + 1}`,
    user_email: (row.user_email ?? row.userEmail ?? 'Anonymous').toString(),
    rating: ratingNum,
    category: (row.category ?? 'General').toString(),
    message: (row.message ?? '').toString(),
    created_at: (row.created_at ?? row.createdAt ?? row.date ?? '').toString(),
    synced_to_server: syncedVal
  };
}

function normalizeProgressItem(row, index) {
  const pDate = extractProgressDate(row);
  if (row && (row.child_id !== undefined || row.stars_earned !== undefined || row.module_name !== undefined)) {
    const cid = row.child_id ?? (index + 1);
    const explicitName = row.child_name || row.name || '';
    return {
      id: row.id || row.docId || `child_${cid}`,
      name: resolveChildLabel(cid, explicitName),
      ageGroup: row.ageGroup ? String(row.ageGroup) : (row.subject_key ? String(row.subject_key) : '3-4 Years'),
      stars: parseInt(row.stars ?? row.stars_earned ?? row.total_stars ?? 0, 10) || 0,
      lessons: parseInt(row.lessons ?? row.completed_lessons ?? 0, 10) || 0,
      lastModule: row.lastModule ? String(row.lastModule) : (row.module_name ? String(row.module_name) : 'english_abc'),
      progressDate: pDate,
      completedItems: Array.isArray(row.completedItems) ? row.completedItems : []
    };
  }
  const match = String(row?.name || '').match(/ID #(\d+)|Child #(\d+)/);
  const cid = match ? (match[1] || match[2]) : undefined;
  const rawName = String(row?.name || `Learner ${index + 1}`).replace(/\s*\(ID #\d+\)/, '').replace(/^Child #\d+$/, '');
  return {
    id: row?.id || row?.docId || `learner_${index + 1}`,
    name: resolveChildLabel(cid, rawName),
    ageGroup: (row?.ageGroup ?? '3-4 Years').toString(),
    stars: parseInt(row?.stars ?? 0, 10) || 0,
    lessons: parseInt(row?.lessons ?? 0, 10) || 0,
    lastModule: (row?.lastModule ?? 'english_abc').toString(),
    progressDate: pDate,
    completedItems: Array.isArray(row?.completedItems) ? row.completedItems : []
  };
}

function normalizeSectionValue(rawSection, rawGrade) {
  const s = String(rawSection || '').trim().toLowerCase();
  const g = String(rawGrade || '').trim().toLowerCase();
  if (s === '4-5' || s.includes('4-5') || s.includes('4 to 5') || g === 'kg' || g.includes('kinder')) {
    return '4-5';
  }
  return '3-4';
}

function sectionToGrade(sectionVal) {
  return sectionVal === '4-5' ? 'kg' : 'pg';
}

function formatIslamicAssetPath(raw) {
  const val = String(raw || '').trim().replace(/^["']|["']$/g, '').replace(/\\/g, '/');
  if (!val) return '';
  if (val.startsWith('http://') || val.startsWith('https://')) return val;
  if (val.startsWith('assets/')) return val;
  if (val.startsWith('images/')) return 'assets/' + val;
  return 'assets/images/' + val;
}

function normalizeIslamicItem(row, index) {
  const section = normalizeSectionValue(row.section, row.grade);
  const id = (row.id ?? `isl_${index + 1}`).toString().trim();
  const isAdminItem = Boolean(row.isAdminItem || row.is_admin_item || adminOverrideIds.has(id));
  return {
    id,
    category: (row.category ?? 'Basic Duas').toString(),
    section,
    grade: sectionToGrade(section),
    arabic: (row.arabic ?? '').toString(),
    titleEn: (row.titleEn ?? row.translationEn ?? '').toString(),
    titleUr: (row.titleUr ?? row.translationUr ?? '').toString(),
    imagePath: formatIslamicAssetPath(row.imagePath ?? row.image ?? ''),
    order: parseInt(row.order ?? (index + 1), 10) || (index + 1),
    isAdminItem
  };
}

function defaultSubModuleForModule(modId) {
  const map = {
    english_abc: 'learn_alphabets',
    urdu_haroof: 'learn_haroof',
    numbers: 'counting_objects',
    body_parts: 'body_parts_main',
    shapes_colors: 'shapes_colors_main',
    islamic_learning: 'islamic_basic_duas',
    moral_stories: 'english_stories'
  };
  return map[modId] || 'general';
}

function getDefaultStarsForType(itemType, activeConfig) {
  const rewards = (activeConfig && activeConfig.rewards)
    ? activeConfig.rewards
    : defaultConfig.rewards;
  return itemType === 'lesson'
    ? (parseInt(rewards.lessonCompleteStars, 10) || 10)
    : (parseInt(rewards.quizCorrectStars, 10) || 5);
}

function normalizeQuizItem(row, index, activeConfig) {
  const rawOptions = Array.isArray(row.options)
    ? row.options
    : String(row.options || '').split(',');
  const options = rawOptions.map(s => String(s || '').trim()).filter(Boolean);
  const modId = String(row.moduleId || row.module_id || row.module || 'english_abc').trim().toLowerCase() || 'english_abc';
  const ageGroup = normalizeSectionValue(row.ageGroup ?? row.age_group ?? row.section, '');
  const subModule = String(row.subModule || row.sub_module || row.screenTag || defaultSubModuleForModule(modId)).trim();
  const rawType = String(row.itemType || row.item_type || row.type || 'quiz').trim().toLowerCase();
  const itemType = rawType === 'lesson' ? 'lesson' : 'quiz';
  const fallbackStars = getDefaultStarsForType(itemType, activeConfig);
  const id = String(row.id ?? `q_${index + 1}`).trim();
  const isAdminItem = Boolean(row.isAdminItem || row.is_admin_item || adminOverrideIds.has(id));
  const rawImg = row.imagePath ?? row.image ?? row.coverImage ?? '';

  return {
    id,
    moduleId: modId,
    module: modId,
    ageGroup,
    subModule,
    itemType,
    type: itemType,
    starsReward: parseInt(row.starsReward ?? row.stars_reward ?? fallbackStars, 10) || fallbackStars,
    order: parseInt(row.order ?? (index + 1), 10) || (index + 1),
    questionEn: String(row.questionEn ?? row.contentEn ?? row.titleEn ?? '').trim(),
    questionUr: String(row.questionUr ?? row.contentUr ?? row.titleUr ?? '').trim(),
    correctAnswer: String(row.correctAnswer ?? row.correct_answer ?? '').trim(),
    imagePath: formatIslamicAssetPath(rawImg),
    options,
    isAdminItem
  };
}

let loadedConfig = JSON.parse(localStorage.getItem(STORAGE_KEY)) || {};
let config = {
  ...defaultConfig,
  ...loadedConfig,
  rewards: { ...defaultConfig.rewards, ...(loadedConfig.rewards || {}) },
  modules: Array.isArray(loadedConfig.modules) && loadedConfig.modules.length
    ? loadedConfig.modules
    : defaultConfig.modules,
  quizItems: Array.isArray(loadedConfig.quizItems)
    ? loadedConfig.quizItems.map((item, idx) => normalizeQuizItem(item, idx, defaultConfig))
    : defaultConfig.quizItems.map((item, idx) => normalizeQuizItem(item, idx, defaultConfig)),
  islamicItems: Array.isArray(loadedConfig.islamicItems)
    ? loadedConfig.islamicItems.map(normalizeIslamicItem)
    : defaultConfig.islamicItems.map(normalizeIslamicItem),
  progressRecords: Array.isArray(loadedConfig.progressRecords)
    ? loadedConfig.progressRecords.map(normalizeProgressItem)
    : defaultConfig.progressRecords
};

config.quizItems.forEach(q => { if (q.isAdminItem) adminOverrideIds.add(q.id); });
config.islamicItems.forEach(i => { if (i.isAdminItem) adminOverrideIds.add(i.id); });
saveAdminOverrideIds();

let feedbacks = (JSON.parse(localStorage.getItem(FEEDBACK_KEY)) || defaultFeedback).map(normalizeFeedbackItem);

async function upsertDocToFirestore(collectionName, docId, payload) {
  const db = await waitForFirestoreDb();
  if (!db) throw new Error('Firestore DB is not initialized yet.');
  if (typeof db.collection === 'function') {
    await db.collection(collectionName).doc(docId).set(payload, { merge: true });
  } else {
    const fs = await getModularFirestoreApi();
    await fs.setDoc(fs.doc(db, collectionName, docId), payload, { merge: true });
  }
}

async function deleteDocFromFirestore(collectionName, docId) {
  const db = await waitForFirestoreDb();
  if (!db) throw new Error('Firestore DB is not initialized yet.');
  if (typeof db.collection === 'function') {
    await db.collection(collectionName).doc(docId).delete();
  } else {
    const fs = await getModularFirestoreApi();
    await fs.deleteDoc(fs.doc(db, collectionName, docId));
  }
}

async function fetchCollectionDocs(collectionName) {
  const db = await waitForFirestoreDb();
  if (!db) return null;
  if (typeof db.collection === 'function') {
    const snap = await db.collection(collectionName).get();
    return snap.docs.map(d => ({ id: d.id, ...(d.data() || {}) }));
  } else {
    const fs = await getModularFirestoreApi();
    const snap = await fs.getDocs(fs.collection(db, collectionName));
    return snap.docs.map(d => ({ id: d.id, ...(d.data() || {}) }));
  }
}

async function upsertSectionToFirestore(sectionId, payload) {
  await upsertDocToFirestore(SECTIONS_COLLECTION, sectionId, payload);
}

async function deleteSectionFromFirestore(sectionId) {
  await deleteDocFromFirestore(SECTIONS_COLLECTION, sectionId);
}

async function upsertQuizItemToFirestore(itemId, payload) {
  await upsertDocToFirestore(QUIZ_COLLECTION, itemId, { ...payload, isAdminItem: true });
}

async function deleteQuizItemDocFromFirestore(itemId) {
  if (!itemId) return;
  if (
    typeof window.deleteQuizItemFromFirestore === 'function' &&
    window.deleteQuizItemFromFirestore !== deleteQuizItemDocFromFirestore
  ) {
    await window.deleteQuizItemFromFirestore(itemId);
    return;
  }
  await deleteDocFromFirestore(QUIZ_COLLECTION, String(itemId));
}

async function upsertIslamicItemToFirestore(itemId, payload) {
  await upsertDocToFirestore(ISLAMIC_COLLECTION, itemId, { ...payload, isAdminItem: true });
}

async function deleteIslamicItemFromFirestore(itemId) {
  await deleteDocFromFirestore(ISLAMIC_COLLECTION, itemId);
}

function slugifyDocId(label) {
  return String(label || 'learner')
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '') || 'learner';
}

async function syncProgressRecordToFirestore(rec) {
  if (!rec || !rec.name) return;
  const docId = slugifyDocId(rec.name);
  const pDate = extractProgressDate(rec);
  await upsertDocToFirestore(PROGRESS_COLLECTION, docId, {
    ...rec,
    docId,
    progressDate: pDate,
    updatedAt: new Date().toISOString()
  });
}

async function syncLearningSectionsFromFirestore() {
  try {
    const rawRows = await fetchCollectionDocs(SECTIONS_COLLECTION);
    if (!rawRows || rawRows.length === 0) {
      renderAll();
      return;
    }

    const mergedMap = new Map();
    (defaultConfig.modules || []).forEach((m, idx) => {
      mergedMap.set(m.id, {
        id: m.id,
        titleEn: m.titleEn || m.id,
        titleUr: m.titleUr || '',
        promptEn: m.promptEn || '',
        promptUr: m.promptUr || '',
        order: parseInt(m.order ?? (idx + 1), 10) || (idx + 1),
        enabled: m.enabled !== false
      });
    });

    rawRows.forEach((d, idx) => {
      const id = d.id || d.docId;
      if (!id) return;
      const prev = mergedMap.get(id) || {};
      mergedMap.set(id, {
        id,
        titleEn: d.titleEn ?? prev.titleEn ?? id,
        titleUr: d.titleUr ?? prev.titleUr ?? '',
        promptEn: d.promptEn ?? prev.promptEn ?? '',
        promptUr: d.promptUr ?? prev.promptUr ?? '',
        order: parseInt(d.order ?? prev.order ?? (idx + 1), 10) || (idx + 1),
        enabled: d.enabled !== undefined ? d.enabled !== false : (prev.enabled !== false)
      });
    });

    config.modules = Array.from(mergedMap.values()).sort((a, b) => a.order - b.order);
    localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
    renderAll();
  } catch (err) {
    console.error('Failed to load learning_sections from Firestore:', err);
    renderAll();
  }
}

async function syncQuizItemsFromFirestore() {
  try {
    const rawRows = await fetchCollectionDocs(QUIZ_COLLECTION);
    if (rawRows === null) return;

    const firestoreMap = new Map();
    rawRows.map((q, idx) => normalizeQuizItem(q, idx, config)).forEach(q => {
      if (q.id) firestoreMap.set(q.id, q);
    });

    const resultList = [];
    DEFAULT_QUIZ_ITEMS.map((item, idx) => normalizeQuizItem(item, idx, config)).forEach(defItem => {
      if (firestoreMap.has(defItem.id)) {
        resultList.push(firestoreMap.get(defItem.id));
        firestoreMap.delete(defItem.id);
      } else if (!adminOverrideIds.has(defItem.id)) {
        resultList.push(defItem);
      }
    });

    firestoreMap.forEach(extraItem => resultList.push(extraItem));

    config.quizItems = resultList.sort((a, b) => a.order - b.order);
    localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
    renderQuizTable();
  } catch (err) {
    console.error('Failed to load quiz_items from Firestore:', err);
  }
}

async function syncIslamicItemsFromFirestore() {
  try {
    const rawRows = await fetchCollectionDocs(ISLAMIC_COLLECTION);
    if (rawRows === null) return;

    const firestoreMap = new Map();
    rawRows.map(normalizeIslamicItem).forEach(item => {
      if (item.id) firestoreMap.set(item.id, item);
    });

    const resultList = [];
    DEFAULT_ISLAMIC_ITEMS.map(normalizeIslamicItem).forEach(defItem => {
      if (firestoreMap.has(defItem.id)) {
        resultList.push(firestoreMap.get(defItem.id));
        firestoreMap.delete(defItem.id);
      } else if (!adminOverrideIds.has(defItem.id)) {
        resultList.push(defItem);
      }
    });

    firestoreMap.forEach(extraItem => resultList.push(extraItem));

    config.islamicItems = resultList.sort((a, b) => a.order - b.order);
    localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
    renderAll();
  } catch (err) {
    console.error('Failed to load islamic_content from Firestore:', err);
  }
}

async function syncProgressFromFirestore() {
  try {
    const rawRows = await fetchCollectionDocs(PROGRESS_COLLECTION);
    if (rawRows && rawRows.length > 0) {
      config.progressRecords = rawRows.map(normalizeProgressItem);
      localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
    }
    if (typeof window.loadFirestoreUserProgress === 'function') {
      await window.loadFirestoreUserProgress();
    } else {
      renderProgressTable();
    }
  } catch (err) {
    console.error('Failed to load user_progress from Firestore:', err);
    renderProgressTable();
  }
}

function syncScreenDropdownByModule(preferredSubModule) {
  const modSelect = document.getElementById('qModId');
  const subSelect = document.getElementById('qSubModule');
  if (!modSelect || !subSelect) return;

  const selectedMod = modSelect.value;
  const optgroups = subSelect.querySelectorAll('optgroup');
  let matchedGroup = null;

  for (const group of optgroups) {
    const labelText = group.getAttribute('label') || '';
    const matches = labelText.includes(`(${selectedMod})`);
    group.hidden = !matches;
    if (matches) matchedGroup = group;
  }

  if (preferredSubModule) {
    const hasOption = Array.from(subSelect.options).some(opt => opt.value === preferredSubModule);
    if (hasOption) {
      subSelect.value = preferredSubModule;
      return;
    }
  }

  if (matchedGroup) {
    const firstOption = matchedGroup.querySelector('option');
    if (firstOption) subSelect.value = firstOption.value;
  }
}

async function restoreDefaultContent() {
  const adminQuizIds = new Set(Array.from(adminOverrideIds));
  config.quizItems.forEach(q => { if (q.isAdminItem) adminQuizIds.add(q.id); });
  config.islamicItems.forEach(i => { if (i.isAdminItem) adminQuizIds.add(i.id); });

  const defaultQuizMap = new Map(DEFAULT_QUIZ_ITEMS.map((d, idx) => [d.id, normalizeQuizItem(d, idx, config)]));
  const defaultIslamicMap = new Map(DEFAULT_ISLAMIC_ITEMS.map((d, idx) => [d.id, normalizeIslamicItem(d, idx)]));

  for (const id of adminQuizIds) {
    try { await deleteQuizItemDocFromFirestore(id); } catch (err) { console.warn('Restore deleteQuizItem failed:', id, err); }
    try { await deleteIslamicItemFromFirestore(id); } catch (err) { console.warn('Restore deleteIslamicItem failed:', id, err); }
    if (defaultQuizMap.has(id)) {
      try {
        await upsertDocToFirestore(QUIZ_COLLECTION, id, {
          ...defaultQuizMap.get(id),
          isAdminItem: false,
          updatedAt: new Date().toISOString()
        });
      } catch (err) { console.warn('Restore upsertQuizItem failed:', id, err); }
    }
    if (defaultIslamicMap.has(id)) {
      try {
        await upsertDocToFirestore(ISLAMIC_COLLECTION, id, {
          ...defaultIslamicMap.get(id),
          isAdminItem: false,
          updatedAt: new Date().toISOString()
        });
      } catch (err) { console.warn('Restore upsertIslamicItem failed:', id, err); }
    }
  }

  adminOverrideIds.clear();
  saveAdminOverrideIds();

  config.quizItems = DEFAULT_QUIZ_ITEMS.map((item, idx) =>
    normalizeQuizItem({ ...item, order: item.order || idx + 1, isAdminItem: false }, idx, config)
  );
  config.islamicItems = DEFAULT_ISLAMIC_ITEMS.map((item, idx) =>
    normalizeIslamicItem({ ...item, order: item.order || idx + 1, isAdminItem: false }, idx)
  );

  persist();
  notify('Admin changes removed; base content kept intact!');
}

function notify(msg) {
  const t = document.getElementById('toast');
  if (!t) return;
  t.textContent = msg;
  t.style.display = 'block';
  setTimeout(() => (t.style.display = 'none'), 2200);
}

function persist() {
  config.lastUpdated = new Date().toISOString().slice(0, 10);
  localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
  localStorage.setItem(FEEDBACK_KEY, JSON.stringify(feedbacks));
  localStorage.setItem(CHILDREN_MAP_KEY, JSON.stringify(childrenMap));
  saveAdminOverrideIds();
  renderAll();
}

function switchTab(tabId, btn) {
  document.querySelectorAll('.card').forEach(c => c.classList.add('hidden'));
  document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
  const targetCard = document.getElementById(tabId);
  if (targetCard) targetCard.classList.remove('hidden');
  if (btn) btn.classList.add('active');
  if (tabId === 'modulesTab') {
    syncLearningSectionsFromFirestore();
  } else if (tabId === 'quizTab') {
    syncScreenDropdownByModule();
    syncQuizItemsFromFirestore();
  } else if (tabId === 'islamicTab') {
    syncIslamicItemsFromFirestore();
  } else if (tabId === 'usersTab') {
    syncProgressFromFirestore();
  }
}

async function saveModule() {
  const id = document.getElementById('modId').value.trim();
  if (!id) return alert('Section / Module ID is required');
  const existing = config.modules.find(m => m.id === id);
  const item = {
    id,
    titleEn: document.getElementById('modTitleEn').value.trim() || id,
    titleUr: document.getElementById('modTitleUr').value.trim() || '',
    promptEn: document.getElementById('modPromptEn').value.trim() || '',
    promptUr: document.getElementById('modPromptUr').value.trim() || '',
    order: parseInt(document.getElementById('modOrder').value || '1', 10),
    enabled: existing ? existing.enabled !== false : true,
    updatedAt: new Date().toISOString()
  };

  try {
    await upsertSectionToFirestore(id, item);
  } catch (err) {
    console.error('Firestore saveModule error:', err);
    alert('Firestore mein save nahi ho saka: ' + err.message);
    return;
  }

  const idx = config.modules.findIndex(m => m.id === id);
  if (idx >= 0) config.modules[idx] = item;
  else config.modules.push(item);
  config.modules.sort((a, b) => a.order - b.order);
  persist();
  notify('Section saved to Firestore!');
}

function editModule(id) {
  const m = config.modules.find(x => x.id === id);
  if (!m) return;
  document.getElementById('modId').value = m.id;
  document.getElementById('modTitleEn').value = m.titleEn;
  document.getElementById('modTitleUr').value = m.titleUr;
  document.getElementById('modPromptEn').value = m.promptEn;
  document.getElementById('modPromptUr').value = m.promptUr;
  document.getElementById('modOrder').value = m.order;
}

async function toggleModule(id) {
  const m = config.modules.find(x => x.id === id);
  if (!m) return;
  const nextEnabled = !(m.enabled !== false);

  try {
    await upsertSectionToFirestore(id, {
      enabled: nextEnabled,
      updatedAt: new Date().toISOString()
    });
  } catch (err) {
    console.error('Firestore toggleModule error:', err);
    alert('Firestore status update nahi ho saka: ' + err.message);
    return;
  }

  m.enabled = nextEnabled;
  persist();
  notify('Section status updated');
}

async function deleteModule(id) {
  try {
    await deleteSectionFromFirestore(id);
  } catch (err) {
    console.error('Firestore deleteModule error:', err);
    alert('Firestore se delete nahi ho saka: ' + err.message);
    return;
  }

  config.modules = config.modules.filter(m => m.id !== id);
  persist();
  notify('Section deleted');
}

function clearQuizForm() {
  const qIdEl = document.getElementById('qId');
  const qModEl = document.getElementById('qModId');
  const qAgeEl = document.getElementById('qAgeGroup');
  const qTypeEl = document.getElementById('qType');
  const qCorrectEl = document.getElementById('qCorrect');
  const qEnEl = document.getElementById('qEn');
  const qUrEl = document.getElementById('qUr');
  const qOptEl = document.getElementById('qOptions');
  const qImgEl = document.getElementById('qImage');
  const qOrderEl = document.getElementById('qOrder');

  if (qIdEl) qIdEl.value = '';
  if (qModEl) qModEl.value = 'english_abc';
  if (qAgeEl) qAgeEl.value = '3-4';
  syncScreenDropdownByModule('learn_alphabets');
  if (qTypeEl) qTypeEl.value = 'quiz';
  if (qCorrectEl) qCorrectEl.value = '';
  if (qEnEl) qEnEl.value = '';
  if (qUrEl) qUrEl.value = '';
  if (qOptEl) qOptEl.value = '';
  if (qImgEl) qImgEl.value = '';
  if (qOrderEl) qOrderEl.value = String((config.quizItems.length || 0) + 1);
}

async function saveQuiz() {
  const id = document.getElementById('qId').value.trim();
  if (!id) return alert('Item / Question ID is required');

  const rawMod = document.getElementById('qModId').value.trim().toLowerCase() || 'english_abc';
  const ageEl = document.getElementById('qAgeGroup');
  const subEl = document.getElementById('qSubModule');
  const typeEl = document.getElementById('qType');
  const imgEl = document.getElementById('qImage');
  const orderEl = document.getElementById('qOrder');
  const itemType = typeEl ? typeEl.value : 'quiz';

  markAdminItemId(id);

  const item = normalizeQuizItem({
    id,
    moduleId: rawMod,
    ageGroup: ageEl ? ageEl.value : '3-4',
    subModule: subEl ? subEl.value : defaultSubModuleForModule(rawMod),
    itemType,
    starsReward: getDefaultStarsForType(itemType, config),
    order: orderEl ? parseInt(orderEl.value || '1', 10) : 1,
    questionEn: document.getElementById('qEn').value.trim(),
    questionUr: document.getElementById('qUr').value.trim(),
    correctAnswer: document.getElementById('qCorrect').value.trim(),
    imagePath: imgEl ? imgEl.value.trim() : '',
    options: document.getElementById('qOptions').value.split(',').map(s => s.trim()).filter(Boolean),
    isAdminItem: true
  }, config.quizItems.length, config);

  try {
    await upsertQuizItemToFirestore(id, {
      ...item,
      updatedAt: new Date().toISOString()
    });
  } catch (err) {
    console.error('Firestore saveQuiz error:', err);
    alert('Firestore mein content/quiz save nahi ho saka: ' + err.message);
    return;
  }

  const idx = config.quizItems.findIndex(q => q.id === id);
  if (idx >= 0) config.quizItems[idx] = item;
  else config.quizItems.push(item);
  config.quizItems.sort((a, b) => a.order - b.order);
  persist();
  notify('Content / Quiz saved & live in Firestore!');
}

function editQuiz(id) {
  const q = config.quizItems.find(x => x.id === id);
  if (!q) return;
  document.getElementById('qId').value = q.id;
  document.getElementById('qModId').value = q.moduleId;
  if (document.getElementById('qAgeGroup')) document.getElementById('qAgeGroup').value = q.ageGroup || '3-4';
  syncScreenDropdownByModule(q.subModule);
  if (document.getElementById('qType')) document.getElementById('qType').value = q.itemType || 'quiz';
  if (document.getElementById('qOrder')) document.getElementById('qOrder').value = q.order || 1;
  if (document.getElementById('qImage')) document.getElementById('qImage').value = q.imagePath || '';
  document.getElementById('qEn').value = q.questionEn || '';
  document.getElementById('qUr').value = q.questionUr || '';
  document.getElementById('qCorrect').value = q.correctAnswer || '';
  document.getElementById('qOptions').value = Array.isArray(q.options) ? q.options.join(', ') : '';
}

async function deleteQuiz(id) {
  try {
    await deleteQuizItemDocFromFirestore(id);
  } catch (err) {
    console.error('Firestore deleteQuiz error:', err);
    alert('Firestore se delete nahi ho saka: ' + err.message);
    return;
  }

  unmarkAdminItemId(id);
  config.quizItems = config.quizItems.filter(q => q.id !== id);
  persist();
  notify('Item deleted from admin & Firestore!');
}

async function recordItemCompletionProgress(learnerName, itemId, isCorrect = true) {
  const item = config.quizItems.find(q => q.id === itemId);
  if (!item || !isCorrect) return null;

  const earned = parseInt(item.starsReward ?? getDefaultStarsForType(item.itemType, config), 10) || 5;
  const todayStr = new Date().toISOString().slice(0, 10);
  let rec = config.progressRecords.find(
    r => String(r.name).toLowerCase() === String(learnerName || '').trim().toLowerCase()
  );

  if (!rec) {
    rec = {
      name: String(learnerName || 'ansa (ID #2)').trim(),
      ageGroup: `${item.ageGroup || '3-4'} Years`,
      stars: 0,
      lessons: 0,
      lastModule: item.moduleId || 'english_abc',
      progressDate: todayStr,
      completedItems: []
    };
    config.progressRecords.push(rec);
  }

  const completedSet = new Set(Array.isArray(rec.completedItems) ? rec.completedItems : []);
  if (!completedSet.has(item.id)) {
    completedSet.add(item.id);
    rec.completedItems = Array.from(completedSet);
    rec.stars = (parseInt(rec.stars, 10) || 0) + earned;
    rec.lessons = (parseInt(rec.lessons, 10) || 0) + 1;
  }
  rec.lastModule = item.moduleId || rec.lastModule;
  rec.progressDate = todayStr;

  try {
    await syncProgressRecordToFirestore(rec);
  } catch (err) {
    console.error('Firestore progress sync error:', err);
  }

  persist();
  return rec;
}

window.recordItemCompletionProgress = recordItemCompletionProgress;

async function saveIslamic() {
  const id = document.getElementById('islId').value.trim();
  if (!id) return alert('Item ID is required');
  const sectionEl = document.getElementById('islSection');
  const section = normalizeSectionValue(sectionEl ? sectionEl.value : '3-4', '');
  const imgEl = document.getElementById('islImage');
  const imagePath = formatIslamicAssetPath(imgEl ? imgEl.value : '');

  markAdminItemId(id);

  const item = normalizeIslamicItem({
    id,
    category: document.getElementById('islCategory').value,
    section,
    grade: sectionToGrade(section),
    arabic: document.getElementById('islArabic').value.trim(),
    titleEn: document.getElementById('islEn').value.trim(),
    titleUr: document.getElementById('islUr').value.trim(),
    imagePath,
    order: parseInt(document.getElementById('islOrder').value || '1', 10),
    isAdminItem: true
  }, config.islamicItems.length);

  try {
    await upsertIslamicItemToFirestore(id, {
      ...item,
      updatedAt: new Date().toISOString()
    });
  } catch (err) {
    console.error('Firestore saveIslamic error:', err);
    alert('Firestore mein Islamic item save nahi ho saka: ' + err.message);
    return;
  }

  const idx = config.islamicItems.findIndex(x => x.id === id);
  if (idx >= 0) config.islamicItems[idx] = item;
  else config.islamicItems.push(item);
  config.islamicItems.sort((a, b) => a.order - b.order);
  persist();
  notify('Islamic item saved & synced!');
}

function editIslamic(id) {
  const item = config.islamicItems.find(x => x.id === id);
  if (!item) return;
  const section = normalizeSectionValue(item.section, item.grade);
  document.getElementById('islId').value = item.id;
  document.getElementById('islCategory').value = item.category;
  if (document.getElementById('islSection')) document.getElementById('islSection').value = section;
  document.getElementById('islArabic').value = item.arabic;
  document.getElementById('islEn').value = item.titleEn;
  document.getElementById('islUr').value = item.titleUr;
  if (document.getElementById('islImage')) {
    document.getElementById('islImage').value = item.imagePath || '';
    if (typeof previewIslamicAssetImage === 'function') previewIslamicAssetImage();
  }
  document.getElementById('islOrder').value = item.order;
}

async function deleteIslamic(id) {
  try {
    await deleteIslamicItemFromFirestore(id);
  } catch (err) {
    console.error('Firestore deleteIslamic error:', err);
    alert('Firestore se Islamic item delete nahi ho saka: ' + err.message);
    return;
  }

  unmarkAdminItemId(id);
  config.islamicItems = config.islamicItems.filter(x => x.id !== id);
  persist();
  notify('Islamic item deleted!');
}

function saveRewards() {
  config.version = document.getElementById('cfgVersion').value.trim() || '1.0.0';
  config.rewards = {
    lessonCompleteStars: parseInt(document.getElementById('cfgLessonStars').value || '10', 10),
    quizCorrectStars: parseInt(document.getElementById('cfgQuizStars').value || '5', 10),
    dailyGoalMinutes: parseInt(document.getElementById('cfgDailyCap').value || '45', 10)
  };
  persist();
  notify('Stars & progress rules updated!');
}

async function saveProgressRecord() {
  const nameInput = document.getElementById('progName');
  if (!nameInput) return;
  const name = nameInput.value.trim();
  if (!name) return alert('Learner / Child Name is required');
  const existing = config.progressRecords.find(r => r.name.toLowerCase() === name.toLowerCase());
  const rec = {
    id: existing?.id || slugifyDocId(name),
    name,
    ageGroup: document.getElementById('progAge')?.value.trim() || '3-4 Years',
    stars: parseInt(document.getElementById('progStars')?.value || '0', 10),
    lessons: parseInt(document.getElementById('progLessons')?.value || '0', 10),
    lastModule: document.getElementById('progModule')?.value.trim() || 'english_abc',
    progressDate: existing?.progressDate || new Date().toISOString().slice(0, 10),
    completedItems: existing && Array.isArray(existing.completedItems) ? existing.completedItems : []
  };

  try { await syncProgressRecordToFirestore(rec); } catch (err) { console.error('Firestore saveProgressRecord error:', err); }

  const idx = config.progressRecords.findIndex(r => r.name.toLowerCase() === name.toLowerCase());
  if (idx >= 0) config.progressRecords[idx] = rec;
  else config.progressRecords.push(rec);
  persist();
  notify('Learner progress saved & synced!');
}

function editProgressRecord(name) {
  const rec = config.progressRecords.find(r => String(r.name) === String(name));
  if (!rec) return;
  if (document.getElementById('progName')) document.getElementById('progName').value = rec.name;
  if (document.getElementById('progAge')) document.getElementById('progAge').value = rec.ageGroup;
  if (document.getElementById('progStars')) document.getElementById('progStars').value = rec.stars;
  if (document.getElementById('progLessons')) document.getElementById('progLessons').value = rec.lessons;
  if (document.getElementById('progModule')) document.getElementById('progModule').value = rec.lastModule;
}

async function deleteProgressRecord(name) {
  const rec = config.progressRecords.find(r => String(r.name) === String(name) || String(r.id) === String(name));
  const docId = rec?.id || slugifyDocId(name);
  try { await deleteDocFromFirestore(PROGRESS_COLLECTION, docId); } catch (err) { console.error('Firestore deleteProgressRecord error:', err); }
  config.progressRecords = config.progressRecords.filter(r => String(r.name) !== String(name) && String(r.id) !== String(name));
  persist();
  notify('Learner record deleted');
}

function markFeedbackApplied(id) {
  const f = feedbacks.find(x => String(x.id) === String(id));
  if (f) { f.synced_to_server = 1; persist(); notify('Marked as Synced'); }
}

function deleteFeedback(id) {
  feedbacks = feedbacks.filter(x => String(x.id) !== String(id));
  persist();
  notify('Feedback deleted');
}

function exportConfig() {
  const blob = new Blob([JSON.stringify(config, null, 2)], { type: 'application/json' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'app_config.json';
  a.click();
  notify('Exported app_config.json!');
}

function importConfig(e) {
  const file = e.target.files[0];
  if (!file) return;
  const reader = new FileReader();
  reader.onload = () => {
    try {
      const parsed = JSON.parse(reader.result);
      if (Array.isArray(parsed)) {
        const first = parsed[0] || {};
        if ('name' in first && ('class_program' in first || 'parent_id' in first)) {
          parsed.forEach(c => { if (c.id !== undefined && c.name) childrenMap[String(c.id)] = String(c.name); });
          config.progressRecords = config.progressRecords.map(normalizeProgressItem);
          persist();
          notify('Children list imported & names matched!');
          return;
        }
        if ('child_id' in first || 'stars_earned' in first || 'module_name' in first) {
          config.progressRecords = parsed.map(normalizeProgressItem);
          persist();
          notify('SQLite user_progress imported with names!');
          return;
        }
        feedbacks = parsed.map(normalizeFeedbackItem);
        persist();
        notify('Feedback list imported!');
        return;
      }
      if (parsed && Array.isArray(parsed.feedbacks) && !parsed.modules) {
        feedbacks = parsed.feedbacks.map(normalizeFeedbackItem);
        persist();
        notify('Feedback JSON imported!');
        return;
      }
      config = {
        ...defaultConfig,
        ...parsed,
        rewards: { ...defaultConfig.rewards, ...(parsed.rewards || {}) },
        modules: Array.isArray(parsed.modules) ? parsed.modules : defaultConfig.modules,
        quizItems: Array.isArray(parsed.quizItems) ? parsed.quizItems.map((item, idx) => normalizeQuizItem(item, idx, parsed)) : [],
        islamicItems: Array.isArray(parsed.islamicItems) ? parsed.islamicItems.map(normalizeIslamicItem) : [],
        progressRecords: Array.isArray(parsed.progressRecords) ? parsed.progressRecords.map(normalizeProgressItem) : []
      };
      if (Array.isArray(parsed.feedbacks)) feedbacks = parsed.feedbacks.map(normalizeFeedbackItem);
      persist();
      notify('Config imported successfully!');
    } catch {
      alert('Invalid JSON file');
    }
  };
  reader.readAsText(file);
}

function formatDateShort(isoStr) {
  if (!isoStr) return '-';
  return isoStr.replace('T', ' ').slice(0, 16);
}

function renderQuizTable() {
  const tbody = document.getElementById('quizTable');
  if (!tbody) return;
  const modFilterEl = document.getElementById('qFilterMod');
  const ageFilterEl = document.getElementById('qFilterAge');
  const selectedMod = modFilterEl ? modFilterEl.value : 'ALL';
  const selectedAge = ageFilterEl ? ageFilterEl.value : 'ALL';

  const items = (Array.isArray(config.quizItems) ? config.quizItems : [])
    .map((q, idx) => normalizeQuizItem(q, idx, config))
    .filter(q => selectedMod === 'ALL' || q.moduleId === selectedMod)
    .filter(q => selectedAge === 'ALL' || q.ageGroup === selectedAge)
    .sort((a, b) => a.order - b.order);

  tbody.innerHTML = items.map(q => `
    <tr>
      <td>${q.order}</td>
      <td><b>${q.id}</b></td>
      <td><span class="badge">${q.moduleId}</span></td>
      <td><span class="badge">${q.ageGroup || '3-4'}</span></td>
      <td>${q.subModule || '-'}</td>
      <td>${q.itemType === 'lesson' ? 'Lesson / Content' : 'Quiz'}</td>
      <td>${q.questionEn || '-'}<br><small>${q.questionUr || ''}</small></td>
      <td>${q.correctAnswer || '-'}</td>
      <td>${Array.isArray(q.options) ? q.options.join(', ') : ''}</td>
      <td>
        <button class="btn-light btn-sm" onclick="editQuiz('${q.id}')">Edit</button>
        <button class="btn-danger btn-sm" onclick="deleteQuiz('${q.id}')">Delete</button>
      </td>
    </tr>
  `).join('');
}

function renderProgressTable() {
  const progressTableEl = document.getElementById('progressTable');
  if (!progressTableEl) return;

  const rows = (Array.isArray(config.progressRecords) ? config.progressRecords : [])
    .map(normalizeProgressItem);

  const learnersEl = document.getElementById('statTotalLearners');
  const starsEl = document.getElementById('statTotalStars');
  const lessonsEl = document.getElementById('statTotalLessons');
  if (learnersEl) learnersEl.textContent = String(rows.length);
  if (starsEl) starsEl.textContent = String(rows.reduce((sum, r) => sum + (parseInt(r.stars, 10) || 0), 0));
  if (lessonsEl) lessonsEl.textContent = String(rows.reduce((sum, r) => sum + (parseInt(r.lessons, 10) || 0), 0));

  progressTableEl.innerHTML = rows.map(r => {
    const safeName = String(r.name).replace(/'/g, "\\'");
    const statusLabel = (r.stars > 0 || r.lessons > 0) ? 'Actively Learning' : 'Started';
    return `
      <tr>
        <td><b>${r.progressDate || '-'}</b></td>
        <td><b>${r.name}</b></td>
        <td>${r.ageGroup}</td>
        <td><span class="badge">★ ${r.stars}</span></td>
        <td>${r.lessons}</td>
        <td>${r.lastModule}</td>
        <td><span class="badge badge-resolved">${statusLabel}</span></td>
        <td>
          <button class="btn-danger btn-sm" onclick="deleteProgressRecord('${safeName}')">Delete</button>
        </td>
      </tr>
    `;
  }).join('');
}

function renderAll() {
  const modulesTableEl = document.getElementById('modulesTable');
  if (modulesTableEl) {
    const modList = Array.isArray(config.modules) && config.modules.length
      ? config.modules
      : defaultConfig.modules;
    modulesTableEl.innerHTML = modList.map(m => `
      <tr>
        <td>${m.order}</td>
        <td><b>${m.id}</b></td>
        <td>${m.titleEn} / ${m.titleUr}</td>
        <td>${m.promptEn} / ${m.promptUr}</td>
        <td><span class="badge">${m.enabled !== false ? 'Active' : 'Hidden'}</span></td>
        <td>
          <button class="btn-light btn-sm" onclick="editModule('${m.id}')">Edit</button>
          <button class="btn-light btn-sm" onclick="toggleModule('${m.id}')">Toggle</button>
          <button class="btn-danger btn-sm" onclick="deleteModule('${m.id}')">Delete</button>
        </td>
      </tr>
    `).join('');
  }

  renderQuizTable();

  const islamicTableEl = document.getElementById('islamicTable');
  if (islamicTableEl) {
    islamicTableEl.innerHTML = config.islamicItems.map(item => `
      <tr>
        <td>${item.order}</td>
        <td><b>${item.id}</b></td>
        <td><span class="badge">${item.category}</span></td>
        <td><span class="badge">${item.section || '3-4'}</span></td>
        <td>${item.arabic}<br><small>${item.titleEn} / ${item.titleUr}</small></td>
        <td><small>${item.imagePath || '-'}</small></td>
        <td>
          <button class="btn-light btn-sm" onclick="editIslamic('${item.id}')">Edit</button>
          <button class="btn-danger btn-sm" onclick="deleteIslamic('${item.id}')">Delete</button>
        </td>
      </tr>
    `).join('');
  }

  if (document.getElementById('cfgVersion')) {
    document.getElementById('cfgVersion').value = config.version;
    document.getElementById('cfgLessonStars').value = config.rewards.lessonCompleteStars;
    document.getElementById('cfgQuizStars').value = config.rewards.quizCorrectStars;
    document.getElementById('cfgDailyCap').value = config.rewards.dailyGoalMinutes;
  }

  renderProgressTable();

  const feedbackTableEl = document.getElementById('feedbackTable');
  if (feedbackTableEl) {
    feedbackTableEl.innerHTML = feedbacks.map(f => `
      <tr>
        <td>${formatDateShort(f.created_at)}<br><small>${f.user_email}</small></td>
        <td>${'⭐'.repeat(f.rating)}</td>
        <td><span class="badge">${f.category}</span></td>
        <td>${f.message}</td>
        <td><b>${f.synced_to_server === 1 ? 'Synced (1)' : 'Offline (0)'}</b></td>
        <td>
          <button class="btn-light btn-sm" onclick="markFeedbackApplied('${f.id}')">Mark Synced</button>
          <button class="btn-danger btn-sm" onclick="deleteFeedback('${f.id}')">Delete</button>
        </td>
      </tr>
    `).join('');
  }
}

window.addEventListener('DOMContentLoaded', () => {
  const qModEl = document.getElementById('qModId');
  if (qModEl) qModEl.addEventListener('change', () => syncScreenDropdownByModule());
  syncScreenDropdownByModule();
  renderAll();
  setTimeout(() => {
    syncLearningSectionsFromFirestore();
    syncQuizItemsFromFirestore();
    syncIslamicItemsFromFirestore();
    syncProgressFromFirestore();
  }, 150);
});