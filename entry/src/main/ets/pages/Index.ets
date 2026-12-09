import { common } from '@kit.AbilityKit';
import { ENDINGS } from '../domain/StoryData';
import type { Ending } from '../domain/StoryData';
import { initialProgress, INITIAL_ENERGY, StoryEngine } from '../domain/StoryEngine';
import type { ChoiceView, Progress, StoryView } from '../domain/StoryEngine';
import { StoryStore } from '../data/StoryStore';

const BG = '#EEF3EE';
const PAPER = '#FAFCF7';
const INK = '#18362F';
const GREEN = '#235446';
const MID = '#4A635C';
const BORDER = '#D8E4D9';
const FOG = '#E1ECE0';
const DARK = '#123C37';
const AMBER = '#F6D392';
const ERROR = '#853B2D';

@Component
struct ChoiceCard {
  @Prop option: ChoiceView = { id: '', label: '', hint: '', blocked: '' };
  @Prop busy: boolean = false;
  onSelect: () => void = () => {};

  build() {
    Column({ space: 5 }) {
      Button(this.option.label)
        .fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.option.blocked ? MID : Color.White)
        .width('100%').height(44).backgroundColor(this.option.blocked ? FOG : GREEN)
        .borderRadius(11).enabled(!this.busy && !this.option.blocked)
        .onClick(() => this.onSelect())
      Text(this.option.blocked || this.option.hint).fontSize(12).fontColor(MID)
    }.alignItems(HorizontalAlign.Start).width('100%').padding(10)
      .backgroundColor(PAPER).border({ width: 1, color: BORDER }).borderRadius(14)
  }
}

@Entry
@Component
struct Index {
  private readonly engine: StoryEngine = new StoryEngine();
  private store: StoryStore | undefined;
  @State progress: Progress = initialProgress();
  @State scene: StoryView = new StoryEngine().view(initialProgress());
  @State tab: number = 0;
  @State ready: boolean = false;
  @State busy: boolean = false;
  @State notice: string = '';

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    this.notice = '';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.store = new StoryStore(context, this.engine);
      this.show(await this.store.load());
      this.ready = true;
    } catch (_) {
      this.ready = false;
      this.notice = '无法读取存档，请重新打开应用或重试。';
    } finally {
      this.busy = false;
    }
  }

  private show(progress: Progress): void {
    this.scene = this.engine.view(progress);
    this.progress = progress;
  }

  private async save(update: (progress: Progress) => Progress, returnToStory: boolean = false): Promise<void> {
    const store = this.store;
    if (!store || !this.ready || this.busy) return;
    this.busy = true;
    this.notice = '';
    try {
      const next = update(this.progress);
      await store.save(next);
      this.show(next);
      if (returnToStory) this.tab = 0;
    } catch (error) {
      this.notice = (error as Error).message || '操作失败，请重试。';
    } finally {
      this.busy = false;
    }
  }

  private startOver(): void {
    if (this.scene.ending) {
      this.save(progress => this.engine.restart(progress), true);
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '重新值夜？',
      message: '本轮将从旧码头开始，已解锁的结局会保留。',
      primaryButton: { value: '继续本轮', action: () => {} },
      secondaryButton: { value: '重新开始', action: () => {
        this.save(progress => this.engine.restart(progress), true);
      } }
    });
  }

  @Builder nav(text: string, index: number) {
    Text(text).width('100%').height(42).textAlign(TextAlign.Center).fontSize(15)
      .fontWeight(this.tab === index ? FontWeight.Bold : FontWeight.Regular)
      .fontColor(this.tab === index ? DARK : MID)
      .backgroundColor(this.tab === index ? FOG : PAPER).borderRadius(10)
  }

  @Builder card() {
    Column({ space: 11 }) {
      Text(this.scene.caption).fontSize(13).fontWeight(FontWeight.Medium).fontColor(AMBER)
      Text(this.scene.heading).fontSize(32).fontWeight(FontWeight.Bold).fontColor(Color.White)
      Divider().color('#538278').strokeWidth(1)
      Text(this.scene.body).fontSize(16).lineHeight(25).fontColor('#EBF2EF').width('100%')
    }.width('100%').alignItems(HorizontalAlign.Start).padding(19).backgroundColor(DARK).borderRadius(19)
  }

  @Builder stats() {
    Row({ space: 9 }) {
      Text('体力 ' + this.scene.energy + ' / ' + INITIAL_ENERGY)
        .fontSize(13).fontWeight(FontWeight.Medium).fontColor(INK).padding(10).backgroundColor(FOG).borderRadius(9)
      Text(this.scene.lens ? '持有备用透镜' : '未取得透镜')
        .fontSize(13).fontColor(INK).padding(10).backgroundColor(PAPER).borderRadius(9)
    }.width('100%')
  }

  @Builder errorMessage() {
    if (this.notice) {
      Text(this.notice).fontSize(13).fontColor(ERROR).width('100%')
    }
  }

  @Builder storyPage() {
    Scroll() {
      Column({ space: 11 }) {
        this.errorMessage()
        this.card()
        this.stats()
        if (this.scene.ending) {
          Button('开始新一轮').width('100%').height(45).backgroundColor(GREEN).enabled(!this.busy)
            .onClick(() => this.startOver())
        } else {
          Text('作出选择').fontSize(18).fontWeight(FontWeight.Bold).fontColor(INK).margin({ top: 4 })
          ForEach(this.scene.choices, (choice: ChoiceView) => {
            ChoiceCard({ option: choice, busy: this.busy, onSelect: () => {
              this.save(progress => this.engine.choose(progress, choice.id));
            } })
          }, (choice: ChoiceView): string => choice.id)
        }
      }.width('100%').constraintSize({ maxWidth: 570 }).padding({ top: 10, bottom: 18, left: 16, right: 16 })
        .alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').align(Alignment.Top).scrollBar(BarState.Auto)
  }

  @Builder journalPage() {
    Scroll() {
      Column({ space: 11 }) {
        this.errorMessage()
        Text('本轮航志').fontSize(26).fontWeight(FontWeight.Bold).fontColor(INK)
        Column({ space: 9 }) {
          if (this.scene.journal.length === 0) {
            Text('作出选择后，就会记录在这里。').fontSize(14).fontColor(MID)
          } else {
            ForEach(this.scene.journal, (choice: string, index: number) => {
              Text((index + 1) + ' · ' + choice).fontSize(14).fontColor(INK).width('100%')
            }, (choice: string): string => choice)
          }
        }.width('100%').alignItems(HorizontalAlign.Start).padding(14).backgroundColor(PAPER).borderRadius(13)
        Text('已解锁结局 ' + this.progress.discovered.length + ' / ' + ENDINGS.length)
          .fontSize(18).fontWeight(FontWeight.Bold).fontColor(INK).margin({ top: 5 })
        ForEach(ENDINGS, (ending: Ending) => {
          Row() {
            Text(this.progress.discovered.includes(ending.id) ? ending.name : '未解锁结局')
              .fontSize(15).fontColor(INK).layoutWeight(1)
            Text(this.progress.discovered.includes(ending.id) ? '已解锁' : '待探索').fontSize(12).fontColor(MID)
          }.height(49).width('100%').padding({ left: 12, right: 12 }).backgroundColor(PAPER).borderRadius(11)
        }, (ending: Ending): string => ending.id + String(this.progress.discovered.includes(ending.id)))
        if (this.progress.trail.length > 0) {
          Button('开始新一轮').width('100%').height(45).backgroundColor(GREEN).enabled(!this.busy)
            .onClick(() => this.startOver())
        }
      }.width('100%').constraintSize({ maxWidth: 570 }).padding({ top: 10, bottom: 18, left: 16, right: 16 })
        .alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').align(Alignment.Top)
  }

  build() {
    Column() {
      Row() {
        Text('雾岸灯塔').fontSize(23).fontWeight(FontWeight.Bold).fontColor(INK).layoutWeight(1)
        if (this.ready) Text(this.busy ? '正在保存' : '进度已保存').fontSize(12).fontColor(MID)
      }.width('100%').constraintSize({ maxWidth: 570 }).height(56).padding({ left: 17, right: 17 })

      if (this.ready) {
        Tabs({ barPosition: BarPosition.End, index: this.tab }) {
          TabContent() { this.storyPage() }.tabBar(this.nav('剧情', 0))
          TabContent() { this.journalPage() }.tabBar(this.nav('航志', 1))
        }.width('100%').layoutWeight(1).barHeight(56).barBackgroundColor(PAPER)
          .onChange((index: number) => { this.tab = index; })
      } else {
        Column({ space: 14 }) {
          if (this.busy) {
            LoadingProgress().width(34).height(34).color(GREEN)
          } else {
            Text(this.notice).fontSize(15).fontColor(ERROR)
            Button('重新读取').backgroundColor(GREEN).onClick(() => this.load())
          }
        }.padding(18).width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%').backgroundColor(BG)
  }
}
