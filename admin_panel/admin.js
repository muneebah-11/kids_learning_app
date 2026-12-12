const STORAGE_KEY = 'kids_learning_admin_config_v2';
const FEEDBACK_KEY = 'kids_learning_admin_feedback_v2';
const CHILDREN_MAP_KEY = 'kids_learning_children_map_v1';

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
  quizItems: [
    { id: 'q1', moduleId: 'body_parts', questionEn: 'Which part helps us see?', questionUr: 'ہم کس حصے سے دیکھتے ہیں؟', correctAnswer: 'Eyes', options: ['Eyes', 'Ears', 'Hands'] }
  ],
  mediaItems: [
    { id: 'haroof_img', moduleId: 'urdu_haroof', type: 'image', path: 'assets/images/haroof_letters.png', label: 'Urdu Haroof Chart' }
  ],
  islamicItems: [
    {
      id: 'bismillah_1',
      category: 'Basic Duas',
      section: '3-4',
      grade: 'pg',
      arabic: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      titleEn: 'In the name of Allah',
      titleUr: 'اللہ کے نام سے شروع',
      imagePath: 'assets/images/pg_eating.png',
      order: 1
    }
  ],
  progressRecords: [
    { name: 'ansa (ID #2)', ageGroup: '3-4 Years', stars: 25, lessons: 3, lastModule: 'english_abc' }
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

function resolveChildLabel(cid, explicitName) {
  const cleanName = explicitName || (cid !== undefined ? childrenMap[String(cid)] : '');
  if (cleanName && cid !== undefined) return `${cleanName} (ID #${cid})`;
  if (cleanName) return String(cleanName);
  if (cid !== undefined) return `Child #${cid}`;
  return 'Learner';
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
  if (row && (row.child_id !== undefined || row.stars_earned !== undefined || row.module_name !== undefined)) {
    const cid = row.child_id ?? (index + 1);
    const explicitName = row.child_name || row.name || '';
    return {
      name: resolveChildLabel(cid, explicitName),
      ageGroup: row.subject_key ? String(row.subject_key) : '3-5 Years',
      stars: parseInt(row.stars_earned ?? row.total_stars ?? 0, 10) || 0,
      lessons: parseInt(row.completed_lessons ?? 0, 10) || 0,
      lastModule: row.module_name ? String(row.module_name) : 'general'
    };
  }
  const match = String(row.name || '').match(/ID #(\d+)|Child #(\d+)/);
  const cid = match ? (match[1] || match[2]) : undefined;
  const rawName = String(row.name || `Learner ${index + 1}`).replace(/\s*\(ID #\d+\)/, '').replace(/^Child #\d+$/, '');
  return {
    name: resolveChildLabel(cid, rawName),
    ageGroup: (row.ageGroup ?? '3-4 Years').toString(),
    stars: parseInt(row.stars ?? 0, 10) || 0,
    lessons: parseInt(row.lessons ?? 0, 10) || 0,
    lastModule: (row.lastModule ?? 'english_abc').toString()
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
  const val = String(raw || '').trim();
  if (!val) return '';
  if (val.startsWith('assets/')) return val;
  if (val.startsWith('images/')) return 'assets/' + val;
  return 'assets/images/' + val;
}

function normalizeIslamicItem(row, index) {
  const section = normalizeSectionValue(row.section, row.grade);
  return {
    id: (row.id ?? `isl_${index + 1}`).toString(),
    category: (row.category ?? 'Basic Duas').toString(),
    section,
    grade: sectionToGrade(section),
    arabic: (row.arabic ?? '').toString(),
    titleEn: (row.titleEn ?? row.translationEn ?? '').toString(),
    titleUr: (row.titleUr ?? row.translationUr ?? '').toString(),
    imagePath: formatIslamicAssetPath(row.imagePath ?? row.image ?? ''),
    order: parseInt(row.order ?? (index + 1), 10) || (index + 1)
  };
}

let loadedConfig = JSON.parse(localStorage.getItem(STORAGE_KEY)) || {};
let config = {
  ...defaultConfig,
  ...loadedConfig,
  rewards: { ...defaultConfig.rewards, ...(loadedConfig.rewards || {}) },
  modules: Array.isArray(loadedConfig.modules) ? loadedConfig.modules : defaultConfig.modules,
  quizItems: Array.isArray(loadedConfig.quizItems) ? loadedConfig.quizItems : defaultConfig.quizItems,
  mediaItems: Array.isArray(loadedConfig.mediaItems) ? loadedConfig.mediaItems : defaultConfig.mediaItems,
  islamicItems: Array.isArray(loadedConfig.islamicItems)
    ? loadedConfig.islamicItems.map(normalizeIslamicItem)
    : defaultConfig.islamicItems,
  progressRecords: Array.isArray(loadedConfig.progressRecords)
    ? loadedConfig.progressRecords.map(normalizeProgressItem)
    : defaultConfig.progressRecords
};

let feedbacks = (JSON.parse(localStorage.getItem(FEEDBACK_KEY)) || defaultFeedback).map(normalizeFeedbackItem);

function notify(msg) {
  const t = document.getElementById('toast');
  t.textContent = msg;
  t.style.display = 'block';
  setTimeout(() => (t.style.display = 'none'), 2200);
}

function persist() {
  config.lastUpdated = new Date().toISOString().slice(0, 10);
  localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
  localStorage.setItem(FEEDBACK_KEY, JSON.stringify(feedbacks));
  localStorage.setItem(CHILDREN_MAP_KEY, JSON.stringify(childrenMap));
  renderAll();
}

function switchTab(tabId, btn) {
  document.querySelectorAll('.card').forEach(c => c.classList.add('hidden'));
  document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
  document.getElementById(tabId).classList.remove('hidden');
  btn.classList.add('active');
}

function saveModule() {
  const id = document.getElementById('modId').value.trim();
  if (!id) return alert('Section / Module ID is required');
  const item = {
    id,
    titleEn: document.getElementById('modTitleEn').value.trim() || id,
    titleUr: document.getElementById('modTitleUr').value.trim() || '',
    promptEn: document.getElementById('modPromptEn').value.trim() || '',
    promptUr: document.getElementById('modPromptUr').value.trim() || '',
    order: parseInt(document.getElementById('modOrder').value || '1', 10),
    enabled: true
  };
  const idx = config.modules.findIndex(m => m.id === id);
  if (idx >= 0) config.modules[idx] = item;
  else config.modules.push(item);
  config.modules.sort((a, b) => a.order - b.order);
  persist();
  notify('Section saved!');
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

function toggleModule(id) {
  const m = config.modules.find(x => x.id === id);
  if (m) { m.enabled = !m.enabled; persist(); notify('Section status updated'); }
}

function deleteModule(id) {
  config.modules = config.modules.filter(m => m.id !== id);
  persist();
  notify('Section deleted');
}

function saveQuiz() {
  const id = document.getElementById('qId').value.trim();
  if (!id) return alert('Item / Question ID is required');
  const item = {
    id,
    moduleId: document.getElementById('qModId').value.trim() || 'english_abc',
    questionEn: document.getElementById('qEn').value.trim(),
    questionUr: document.getElementById('qUr').value.trim(),
    correctAnswer: document.getElementById('qCorrect').value.trim(),
    options: document.getElementById('qOptions').value.split(',').map(s => s.trim()).filter(Boolean)
  };
  const idx = config.quizItems.findIndex(q => q.id === id);
  if (idx >= 0) config.quizItems[idx] = item;
  else config.quizItems.push(item);
  persist();
  notify('Content / Quiz saved!');
}

function editQuiz(id) {
  const q = config.quizItems.find(x => x.id === id);
  if (!q) return;
  document.getElementById('qId').value = q.id;
  document.getElementById('qModId').value = q.moduleId;
  document.getElementById('qEn').value = q.questionEn;
  document.getElementById('qUr').value = q.questionUr;
  document.getElementById('qCorrect').value = q.correctAnswer;
  document.getElementById('qOptions').value = q.options.join(', ');
}

function deleteQuiz(id) {
  config.quizItems = config.quizItems.filter(q => q.id !== id);
  persist();
  notify('Content / Quiz deleted');
}

function onMediaFilePicked(e) {
  const file = e.target.files[0];
  if (!file) return;
  const isAudio = file.type.startsWith('audio/');
  document.getElementById('mediaType').value = isAudio ? 'audio' : 'image';
  const folder = isAudio ? 'assets/audio' : 'assets/images';
  document.getElementById('mediaPath').value = `${folder}/${file.name}`;
  if (!document.getElementById('mediaLabel').value.trim()) {
    document.getElementById('mediaLabel').value = file.name.replace(/\.[^/.]+$/, '');
  }
  if (!document.getElementById('mediaId').value.trim()) {
    document.getElementById('mediaId').value = file.name.replace(/\.[^/.]+$/, '').toLowerCase().replace(/[^a-z0-9_]+/g, '_');
  }
}

function saveMedia() {
  const id = document.getElementById('mediaId').value.trim();
  if (!id) return alert('Media ID is required');
  const item = {
    id,
    moduleId: document.getElementById('mediaModId').value.trim() || 'urdu_haroof',
    type: document.getElementById('mediaType').value,
    path: document.getElementById('mediaPath').value.trim(),
    label: document.getElementById('mediaLabel').value.trim()
  };
  const idx = config.mediaItems.findIndex(m => m.id === id);
  if (idx >= 0) config.mediaItems[idx] = item;
  else config.mediaItems.push(item);
  persist();
  notify('Media entry saved!');
}

function editMedia(id) {
  const m = config.mediaItems.find(x => x.id === id);
  if (!m) return;
  document.getElementById('mediaId').value = m.id;
  document.getElementById('mediaModId').value = m.moduleId;
  document.getElementById('mediaType').value = m.type;
  document.getElementById('mediaPath').value = m.path;
  document.getElementById('mediaLabel').value = m.label;
}

function deleteMedia(id) {
  config.mediaItems = config.mediaItems.filter(m => m.id !== id);
  persist();
  notify('Media entry deleted');
}

function saveIslamic() {
  const id = document.getElementById('islId').value.trim();
  if (!id) return alert('Item ID is required');
  const sectionEl = document.getElementById('islSection');
  const section = normalizeSectionValue(sectionEl ? sectionEl.value : '3-4', '');
  const imgEl = document.getElementById('islImage');
  const imagePath = formatIslamicAssetPath(imgEl ? imgEl.value : '');

  const item = {
    id,
    category: document.getElementById('islCategory').value,
    section,
    grade: sectionToGrade(section),
    arabic: document.getElementById('islArabic').value.trim(),
    titleEn: document.getElementById('islEn').value.trim(),
    titleUr: document.getElementById('islUr').value.trim(),
    imagePath,
    order: parseInt(document.getElementById('islOrder').value || '1', 10)
  };
  const idx = config.islamicItems.findIndex(x => x.id === id);
  if (idx >= 0) config.islamicItems[idx] = item;
  else config.islamicItems.push(item);
  config.islamicItems.sort((a, b) => a.order - b.order);
  persist();
  notify('Islamic item saved!');
}

function editIslamic(id) {
  const item = config.islamicItems.find(x => x.id === id);
  if (!item) return;
  const section = normalizeSectionValue(item.section, item.grade);
  document.getElementById('islId').value = item.id;
  document.getElementById('islCategory').value = item.category;
  if (document.getElementById('islSection')) {
    document.getElementById('islSection').value = section;
  }
  document.getElementById('islArabic').value = item.arabic;
  document.getElementById('islEn').value = item.titleEn;
  document.getElementById('islUr').value = item.titleUr;
  if (document.getElementById('islImage')) {
    document.getElementById('islImage').value = item.imagePath || '';
    if (typeof previewIslamicAssetImage === 'function') previewIslamicAssetImage();
  }
  document.getElementById('islOrder').value = item.order;
}

function deleteIslamic(id) {
  config.islamicItems = config.islamicItems.filter(x => x.id !== id);
  persist();
  notify('Islamic item deleted');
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

function saveProgressRecord() {
  const name = document.getElementById('progName').value.trim();
  if (!name) return alert('Learner / Child Name is required');
  const rec = {
    name,
    ageGroup: document.getElementById('progAge').value.trim() || '3-4 Years',
    stars: parseInt(document.getElementById('progStars').value || '0', 10),
    lessons: parseInt(document.getElementById('progLessons').value || '0', 10),
    lastModule: document.getElementById('progModule').value.trim() || 'english_abc'
  };
  const idx = config.progressRecords.findIndex(r => r.name.toLowerCase() === name.toLowerCase());
  if (idx >= 0) config.progressRecords[idx] = rec;
  else config.progressRecords.push(rec);
  persist();
  notify('Learner progress saved!');
}

function editProgressRecord(name) {
  const rec = config.progressRecords.find(r => String(r.name) === String(name));
  if (!rec) return;
  document.getElementById('progName').value = rec.name;
  document.getElementById('progAge').value = rec.ageGroup;
  document.getElementById('progStars').value = rec.stars;
  document.getElementById('progLessons').value = rec.lessons;
  document.getElementById('progModule').value = rec.lastModule;
}

function deleteProgressRecord(name) {
  config.progressRecords = config.progressRecords.filter(r => String(r.name) !== String(name));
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
          parsed.forEach(c => {
            if (c.id !== undefined && c.name) {
              childrenMap[String(c.id)] = String(c.name);
            }
          });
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
        modules: Array.isArray(parsed.modules) ? parsed.modules : [],
        quizItems: Array.isArray(parsed.quizItems) ? parsed.quizItems : [],
        mediaItems: Array.isArray(parsed.mediaItems) ? parsed.mediaItems : [],
        islamicItems: Array.isArray(parsed.islamicItems) ? parsed.islamicItems.map(normalizeIslamicItem) : [],
        progressRecords: Array.isArray(parsed.progressRecords) ? parsed.progressRecords.map(normalizeProgressItem) : []
      };
      if (Array.isArray(parsed.feedbacks)) {
        feedbacks = parsed.feedbacks.map(normalizeFeedbackItem);
      }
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

function renderAll() {
  document.getElementById('modulesTable').innerHTML = config.modules.map(m => `
    <tr>
      <td>${m.order}</td>
      <td><b>${m.id}</b></td>
      <td>${m.titleEn} / ${m.titleUr}</td>
      <td>${m.promptEn} / ${m.promptUr}</td>
      <td><span class="badge">${m.enabled ? 'Active' : 'Hidden'}</span></td>
      <td>
        <button class="btn-light btn-sm" onclick="editModule('${m.id}')">Edit</button>
        <button class="btn-light btn-sm" onclick="toggleModule('${m.id}')">Toggle</button>
        <button class="btn-danger btn-sm" onclick="deleteModule('${m.id}')">Delete</button>
      </td>
    </tr>
  `).join('');

  document.getElementById('quizTable').innerHTML = config.quizItems.map(q => `
    <tr>
      <td><b>${q.id}</b></td>
      <td>${q.moduleId}</td>
      <td>${q.questionEn}<br><small>${q.questionUr}</small></td>
      <td>${q.correctAnswer}</td>
      <td>${q.options.join(', ')}</td>
      <td>
        <button class="btn-light btn-sm" onclick="editQuiz('${q.id}')">Edit</button>
        <button class="btn-danger btn-sm" onclick="deleteQuiz('${q.id}')">Delete</button>
      </td>
    </tr>
  `).join('');

  document.getElementById('mediaTable').innerHTML = config.mediaItems.map(m => `
    <tr>
      <td><b>${m.id}</b></td>
      <td>${m.moduleId}</td>
      <td><span class="badge">${m.type}</span></td>
      <td>${m.path}</td>
      <td>${m.label}</td>
      <td>
        <button class="btn-light btn-sm" onclick="editMedia('${m.id}')">Edit</button>
        <button class="btn-danger btn-sm" onclick="deleteMedia('${m.id}')">Delete</button>
      </td>
    </tr>
  `).join('');

  document.getElementById('islamicTable').innerHTML = config.islamicItems.map(item => `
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

  document.getElementById('cfgVersion').value = config.version;
  document.getElementById('cfgLessonStars').value = config.rewards.lessonCompleteStars;
  document.getElementById('cfgQuizStars').value = config.rewards.quizCorrectStars;
  document.getElementById('cfgDailyCap').value = config.rewards.dailyGoalMinutes;

  document.getElementById('progressTable').innerHTML = config.progressRecords.map(r => `
    <tr>
      <td><b>${r.name}</b></td>
      <td>${r.ageGroup}</td>
      <td>${r.stars} ⭐</td>
      <td>${r.lessons}</td>
      <td>${r.lastModule}</td>
      <td>
        <button class="btn-light btn-sm" onclick="editProgressRecord('${String(r.name).replace(/'/g, "\\'")}')">Edit</button>
        <button class="btn-danger btn-sm" onclick="deleteProgressRecord('${String(r.name).replace(/'/g, "\\'")}')">Delete</button>
      </td>
    </tr>
  `).join('');

  document.getElementById('feedbackTable').innerHTML = feedbacks.map(f => `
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

renderAll();