const test = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const source = fs.readFileSync(require.resolve('../static/app.js'), 'utf8');
const windows = { model: { ready: false }, translateOnPhone: true };
const response = data => ({ ok: true, json: async () => data });

function start(fetch) {
  const context = vm.createContext({
    location: { hash: '#/l/first' }, fetch, clearTimeout,
    document: { getElementById: () => ({}), addEventListener() {} },
    window: { scrollTo() {}, addEventListener() {} },
  });
  const ready = vm.runInContext(source, context);
  return { context, ready };
}

test('direct lesson uses Windows card and banner rules even without a model', async () => {
  const paths = [];
  const { context, ready } = start(async path => {
    paths.push(path);
    return response(path === '/api/setup' ? windows : { status: { stage: 'error' } });
  });
  await ready;
  assert.deepEqual(paths, ['/api/setup', '/api/lessons/first']);
  const player = Object.create(vm.runInContext('Player.prototype', context));
  Object.assign(player, {
    S: [{ ko: '' }], cur() { return this.S[0]; }, status: { stage: 'done' },
    cardFace: 'blurredEnglish', renderCard() {},
    el: { banner: {}, exportPanel: { style: {} }, exportLink: {} },
  });
  player.renderBanner();
  assert.match(player.el.banner.innerHTML, /아이폰/);
  player.toggleLang();
  assert.equal(player.cardFace, 'english');
  player.toggleLang();
  assert.equal(player.cardFace, 'blurredEnglish');
  player.S[0].ko = '번역';
  player.toggleLang();
  player.toggleLang();
  assert.equal(player.cardFace, 'korean');
});

test('a late setup response cannot reopen a previous lesson or replace current settings', async () => {
  const lessons = [];
  let release;
  const { context, ready } = start(async path => {
    if (path !== '/api/setup') {
      lessons.push(path);
      return response({ status: { stage: 'error' } });
    }
    if (!release) return new Promise(resolve => { release = resolve; });
    return response(windows);
  });
  context.location.hash = '#/l/second';
  await context.route();
  assert.deepEqual(lessons, ['/api/lessons/second']);
  release(response({ model: { ready: true }, translateOnPhone: false }));
  await ready;
  assert.deepEqual(lessons, ['/api/lessons/second']);
  assert.equal(vm.runInContext('setup.translateOnPhone', context), true);
});
