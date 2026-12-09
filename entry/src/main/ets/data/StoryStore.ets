import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { initialProgress, StoryEngine } from '../domain/StoryEngine';
import type { Progress } from '../domain/StoryEngine';

const KEY = 'progress';

export class StoryStore {
  private readonly context: common.UIAbilityContext;
  private readonly engine: StoryEngine;
  private instance: preferences.Preferences | undefined;

  constructor(context: common.UIAbilityContext, engine: StoryEngine) {
    this.context = context;
    this.engine = engine;
  }

  async load(): Promise<Progress> {
    const prefs = await this.open();
    const raw = await prefs.get(KEY, '');
    if (raw === '') return initialProgress();
    if (typeof raw !== 'string') throw new Error('存档格式无效');
    return this.engine.decode(raw);
  }

  async save(progress: Progress): Promise<void> {
    const prefs = await this.open();
    const previous = await prefs.get(KEY, '');
    try {
      await prefs.put(KEY, JSON.stringify(progress));
      await prefs.flush();
    } catch (_) {
      await prefs.put(KEY, previous);
      throw new Error('无法保存这次选择，请重试');
    }
  }

  private async open(): Promise<preferences.Preferences> {
    if (!this.instance) {
      this.instance = await preferences.getPreferences(this.context, { name: 'fogshore_story' });
    }
    return this.instance;
  }
}
