import PlatformView, { Params } from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformView';
import common from '@ohos.app.ability.common';

export class HatomPlayerPlatformView extends PlatformView {
  private viewId: number;
  public playerId: number;
  private context: common.Context;

  constructor(context: common.Context, viewId: number, playerId: number) {
    super();
    this.context = context;
    this.viewId = viewId;
    this.playerId = playerId;
  }

  getView(): WrappedBuilder<[Params]> {
    return new WrappedBuilder(PlayerViewBuilder);
  }

  dispose(): void {
    // Clean up if needed
  }
}

@Component
struct PlayerComponent {
  @Prop params: Params;

  aboutToAppear(): void {
    let view = this.params.platformView as HatomPlayerPlatformView;
    console.info("PlayerComponent aboutToAppear: playerId = " + view.playerId);
  }

  build() {
    XComponent({
      id: (this.params.platformView as HatomPlayerPlatformView).playerId.toString(),
      type: XComponentType.SURFACE,
      libraryname: 'playersdk'
    })
    .onLoad((context?: object) => {
      let view = this.params.platformView as HatomPlayerPlatformView;
      console.info("PlayerComponent XComponent onLoad for playerId: " + view.playerId);
    })
    .onDestroy(() => {
      let view = this.params.platformView as HatomPlayerPlatformView;
      console.info("PlayerComponent XComponent onDestroy for playerId: " + view.playerId);
    })
    .onAreaChange((oldValue: Area, newValue: Area) => {
      let view = this.params.platformView as HatomPlayerPlatformView;
      console.info("PlayerComponent XComponent onAreaChange for playerId: " + view.playerId + 
        ", width: " + newValue.width + ", height: " + newValue.height);
    })
    .width('100%')
    .height('100%')
  }
}

@Builder
function PlayerViewBuilder(params: Params) {
  PlayerComponent({ params: params })
}
