import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { stripTypeScriptTypes } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, test } from 'node:test';
import { pathToFileURL } from 'node:url';

const tmp = await mkdtemp(join(tmpdir(), 'fogshore-tests-'));
after(() => rm(tmp, { recursive: true, force: true }));
const source = new URL('../entry/src/main/ets/', import.meta.url);
for (const path of ['domain/StoryData', 'domain/StoryEngine', 'data/StoryStore']) {
  const code = await readFile(new URL(path + '.ets', source), 'utf8');
  const adapted = code.replace("import { common } from '@kit.AbilityKit';", '')
    .replace("'@kit.ArkData'", "'./ArkDataMock.mjs'")
    .replace(/'\.\/(StoryData)'|'\.\.\/domain\/(StoryEngine)'/g, (_, data, engine) => "'./" + (data ?? engine) + ".mjs'");
  await writeFile(join(tmp, path.split('/').at(-1) + '.mjs'), stripTypeScriptTypes(adapted, { mode: 'transform' }));
}
await writeFile(join(tmp, 'ArkDataMock.mjs'), `
export const preferences = {
  async getPreferences(context, { name }) {
    return context.open(name);
  }
};
`);

const { StoryEngine, initialProgress } = await import(pathToFileURL(join(tmp, 'StoryEngine.mjs')).href);
const { StoryStore } = await import(pathToFileURL(join(tmp, 'StoryStore.mjs')).href);
const engine = new StoryEngine();

function choose(...ids) {
  return ids.reduce((progress, id) => engine.choose(progress, id), initialProgress());
}

class DiskMock {
  failNextFlush = false;

  constructor(name) {
    this.path = join(tmp, name);
  }

  async open(name) {
    assert.equal(name, 'fogshore_story');
    let entries = {};
    try {
      entries = JSON.parse(await readFile(this.path, 'utf8'));
    } catch (error) {
      if (error.code !== 'ENOENT') throw error;
    }
    return {
      get: async (key, fallback) => entries[key] ?? fallback,
      put: async (key, value) => { entries[key] = value; },
      flush: async () => {
        if (this.failNextFlush) {
          this.failNextFlush = false;
          throw new Error('Mock write failure');
        }
        await writeFile(this.path, JSON.stringify(entries));
      }
    };
  }
}

test('正常：初始码头向导显示两个路线和三点体力', () => {
  const view = engine.view(initialProgress());
  assert.equal(view.heading, '旧码头');
  assert.equal(view.energy, 3);
  assert.deepEqual(view.choices.map(choice => choice.id), ['warehouse', 'causeway']);
});

test('正常：携带透镜修复主灯，航志记录全部选择', () => {
  const progress = choose('warehouse', 'bring-lens', 'restore');
  const view = engine.view(progress);
  assert.equal(view.heading, '破雾长明');
  assert.deepEqual(progress.discovered, ['dawn']);
  assert.equal(view.journal.length, 3);
  assert.equal(view.lens, true);
});

test('边界：体力恰好等于行动成本，结果允许到零', () => {
  const before = choose('warehouse', 'bring-lens');
  const view = engine.view(before);
  assert.equal(view.energy, 1);
  assert.equal(view.choices.find(choice => choice.id === 'restore').blocked, '');
  assert.equal(engine.view(engine.choose(before, 'restore')).energy, 0);
});

test('正常：走近路可发出信号，也可选择等待', () => {
  assert.equal(engine.view(choose('causeway', 'signal')).heading, '岸边的微光');
  assert.equal(engine.view(choose('causeway', 'wait')).heading, '潮声未歇');
  assert.equal(engine.view(choose('warehouse', 'leave-lens')).energy, 2);
});

test('异常：无透镜时拒绝修复，越序选择和结局后的选择都拒绝', () => {
  const before = choose('causeway');
  assert.match(engine.view(before).choices[0].blocked, /需要备用透镜/);
  assert.throws(() => engine.choose(before, 'restore'), /需要备用透镜/);
  assert.throws(() => engine.choose(initialProgress(), 'signal'), /当前章节不可用/);
  assert.throws(() => engine.choose(choose('causeway', 'wait'), 'wait'), /当前章节不可用/);
  assert.deepEqual(before.trail, ['causeway']);
});

test('重开：保留收集、清空本轮航志，重复结局只计一次', () => {
  const ending = choose('causeway', 'wait');
  const fresh = engine.restart(ending);
  assert.deepEqual(fresh.trail, []);
  assert.deepEqual(fresh.discovered, ['fog']);
  const again = engine.choose(engine.choose(fresh, 'causeway'), 'wait');
  assert.deepEqual(again.discovered, ['fog']);
});

test('存档校验：拒绝损坏 JSON、伪造结局、重复结局和无效路线', () => {
  for (const invalid of ['{', '{"version":2}', JSON.stringify({ version: 1, trail: ['restore'], discovered: [] }),
    JSON.stringify({ version: 1, trail: ['causeway', 'signal'], discovered: [] }),
    JSON.stringify({ version: 1, trail: [], discovered: ['fog', 'fog'] })]) {
    assert.throws(() => engine.decode(invalid));
  }
});

test('Mock 存储：新建实例从磁盘恢复现场、透镜和结局收集', async () => {
  const disk = new DiskMock('resume.json');
  const initial = new StoryStore(disk, engine);
  assert.deepEqual(await initial.load(), initialProgress());
  const priorEnding = choose('causeway', 'wait');
  const staged = engine.choose(engine.choose(engine.restart(priorEnding), 'warehouse'), 'bring-lens');
  await initial.save(staged);
  const loaded = await new StoryStore(disk, engine).load();
  assert.deepEqual(loaded, staged);
  assert.equal(engine.view(loaded).heading, '灯塔机房');
  assert.equal(engine.view(loaded).lens, true);
  assert.equal(engine.view(loaded).energy, 1);
});

test('Mock 异常：刷盘失败向调用方反馈，重开仍读取先前状态', async () => {
  const disk = new DiskMock('write-failure.json');
  const storage = new StoryStore(disk, engine);
  const previous = choose('warehouse');
  await storage.save(previous);
  disk.failNextFlush = true;
  await assert.rejects(storage.save(engine.choose(previous, 'bring-lens')), /无法保存/);
  assert.deepEqual(await storage.load(), previous);
  assert.deepEqual(await new StoryStore(disk, engine).load(), previous);
});
