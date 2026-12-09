export enum Location {
  Pier = 'pier',
  Store = 'store',
  Tower = 'tower',
  End = 'end'
}

export enum EndingId {
  Dawn = 'dawn',
  Lantern = 'lantern',
  Fog = 'fog'
}

export interface Choice {
  id: string;
  label: string;
  next: Location;
  cost: number;
  takeLens?: boolean;
  needsLens?: boolean;
  ending?: EndingId;
}

export interface Chapter {
  location: Location;
  heading: string;
  caption: string;
  body: string;
  choices: Choice[];
}

export interface Ending {
  id: EndingId;
  name: string;
  body: string;
}

export const CHAPTERS: Chapter[] = [
  {
    location: Location.Pier, heading: '旧码头', caption: '值夜开始',
    body: '傍晚过后，海雾吞没了礁石。灯塔的旋转光束突然熄灭，迟归的测绘船还在外海。船员说过，夜里他们只认灯光。潮水上涨前，你得决定先去哪里。',
    choices: [
      { id: 'warehouse', label: '去仓库寻找备用透镜', next: Location.Store, cost: 1 },
      { id: 'causeway', label: '穿过栈桥直达灯塔', next: Location.Tower, cost: 2 }
    ]
  },
  {
    location: Location.Store, heading: '港务仓库', caption: '发现线索',
    body: '木门后立着一排停用的航标。你从架子上找到一片包在油布里的透镜。搬着它走上塔坡会消耗体力，但塔顶的老灯也许正缺这一片玻璃。',
    choices: [
      { id: 'bring-lens', label: '带上备用透镜', next: Location.Tower, cost: 1, takeLens: true },
      { id: 'leave-lens', label: '轻装前往灯塔', next: Location.Tower, cost: 0 }
    ]
  },
  {
    location: Location.Tower, heading: '灯塔机房', caption: '决定航向',
    body: '灯室的玻璃罩没有损坏，主灯却少了一片透镜。墙上挂着一盏便携信号灯。窗外偶尔传来船笛，船的位置仍被潮雾遮住。',
    choices: [
      { id: 'restore', label: '装上透镜，修复主灯', next: Location.End, cost: 1,
        needsLens: true, ending: EndingId.Dawn },
      { id: 'signal', label: '点亮便携信号灯', next: Location.End, cost: 1, ending: EndingId.Lantern },
      { id: 'wait', label: '留在灯室等待雾散', next: Location.End, cost: 0, ending: EndingId.Fog }
    ]
  }
];

export const ENDINGS: Ending[] = [
  { id: EndingId.Dawn, name: '破雾长明',
    body: '透镜嵌进灯座。白色光束越过外礁，测绘船打出两声短笛，循着航道平安入港。天亮时，你在航志上补记了今晚更换的那片透镜。' },
  { id: EndingId.Lantern, name: '岸边的微光',
    body: '便携信号灯够亮，测绘船看到了你的手势，转向外港锚地。船员在那里平安等到天亮，主灯也排进了次日的检修计划。' },
  { id: EndingId.Fog, name: '潮声未歇',
    body: '雾在凌晨变薄，测绘船早已调头去了临港。你守到交班，把熄灯时刻和自己的选择写进航志。下一次值夜，你还会回来。' }
];
