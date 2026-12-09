import { CHAPTERS, ENDINGS, EndingId, Location } from './StoryData';
import type { Choice, Ending } from './StoryData';

export interface Progress {
  version: number;
  trail: string[];
  discovered: EndingId[];
}

export interface ChoiceView {
  id: string;
  label: string;
  hint: string;
  blocked: string;
}

export interface StoryView {
  heading: string;
  caption: string;
  body: string;
  energy: number;
  lens: boolean;
  choices: ChoiceView[];
  journal: string[];
  ending: Ending | null;
}

interface Route {
  location: Location;
  energy: number;
  lens: boolean;
  journal: string[];
  ending: EndingId | null;
}

export const INITIAL_ENERGY = 3;
const MAX_STEPS = 3;

export function initialProgress(): Progress {
  return { version: 1, trail: [], discovered: [] };
}

export class StoryEngine {
  view(progress: Progress): StoryView {
    const route = this.replay(progress.trail);
    const ending = ENDINGS.find((item: Ending): boolean => item.id === route.ending) ?? null;
    const chapter = CHAPTERS.find(item => item.location === route.location);
    if (ending) {
      return { heading: ending.name, caption: '本轮结局', body: ending.body, energy: route.energy,
        lens: route.lens, choices: [], journal: route.journal, ending: ending };
    }
    if (!chapter) throw new Error('剧情章节不存在');
    const choices = chapter.choices.map((choice: Choice): ChoiceView => {
      const cost = choice.cost === 0 ? '不消耗体力' : '消耗 ' + choice.cost + ' 点体力';
      return { id: choice.id, label: choice.label, hint: cost, blocked: this.blocked(route, choice) };
    });
    return { heading: chapter.heading, caption: chapter.caption, body: chapter.body, energy: route.energy,
      lens: route.lens, choices: choices, journal: route.journal, ending: null };
  }

  choose(progress: Progress, id: string): Progress {
    const route = this.replay(progress.trail);
    this.advance(route, id);
    const discovered = progress.discovered.slice();
    const ending = route.ending;
    if (ending !== null && !discovered.includes(ending)) discovered.push(ending);
    return { version: progress.version, trail: progress.trail.concat([id]), discovered: discovered };
  }

  restart(progress: Progress): Progress {
    return { version: progress.version, trail: [], discovered: progress.discovered.slice() };
  }

  decode(raw: string): Progress {
    const data = JSON.parse(raw) as Progress;
    if (!data || data.version !== 1 || !Array.isArray(data.trail) || data.trail.length > MAX_STEPS ||
      !Array.isArray(data.discovered) || data.discovered.length > ENDINGS.length) {
      throw new Error('存档格式无效');
    }
    const unique: Set<EndingId> = new Set<EndingId>();
    for (const ending of data.discovered) {
      if (unique.has(ending) || !ENDINGS.some(item => item.id === ending)) throw new Error('结局存档格式无效');
      unique.add(ending);
    }
    const route = this.replay(data.trail);
    if (route.ending !== null && !unique.has(route.ending)) throw new Error('当前结局尚未登记');
    return data;
  }

  private replay(trail: string[]): Route {
    const route: Route = { location: Location.Pier, energy: INITIAL_ENERGY, lens: false, journal: [], ending: null };
    for (const id of trail) this.advance(route, id);
    return route;
  }

  private advance(route: Route, id: string): void {
    const chapter = CHAPTERS.find(item => item.location === route.location);
    const choice = chapter?.choices.find(item => item.id === id);
    if (!choice) throw new Error('该选项在当前章节不可用');
    const reason = this.blocked(route, choice);
    if (reason) throw new Error(reason);
    route.energy -= choice.cost;
    route.lens = route.lens || choice.takeLens === true;
    route.location = choice.next;
    route.ending = choice.ending ?? null;
    route.journal.push(choice.label);
  }

  private blocked(route: Route, choice: Choice): string {
    if (choice.needsLens && !route.lens) return '需要备用透镜，仓库里可以找到';
    if (route.energy < choice.cost) return '体力不足';
    return '';
  }
}
