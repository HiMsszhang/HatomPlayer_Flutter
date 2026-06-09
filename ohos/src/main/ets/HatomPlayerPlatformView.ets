import PlatformView, { Params } from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformView';
import common from '@ohos.app.ability.common';
import { HatomPlayerViewFactory } from './HatomPlayerViewFactory';
import playerSDK from 'libplayersdk.so';
import FlutterHatomplayerPlugin from './components/plugin/FlutterHatomplayerPlugin';

export class HatomPlayerPlatformView extends PlatformView {
  private viewId: number;
  public playerId: number;
  private context: common.Context;
  public width: number;
  public height: number;
  public onSizeChanged?: (width: number, height: number) => void;
  // Flag: XComponent surface has loaded and is ready for rendering
  public surfaceReady: boolean = false;
  // Flag: start() was called before the surface was ready; trigger it in onLoad
  public pendingStart: boolean = false;

  constructor(context: common.Context, viewId: number, playerId: number, width: number, height: number) {
    super();
    this.context = context;
    this.viewId = viewId;
    this.playerId = playerId;
    this.width = width;
    this.height = height;
  }

  public updateSize(width: number, height: number): void {
    this.width = width;
    this.height = height;
    if (this.onSizeChanged) {
      this.onSizeChanged(width, height);
    }
  }

  getView(): WrappedBuilder<[Params]> {
    return new WrappedBuilder(PlayerViewBuilder);
  }

  dispose(): void {
    HatomPlayerViewFactory.views.delete(this.playerId);
  }
}

@Component
struct PlayerComponent {
  @Prop params: Params;

  build() {
    XComponent({
      id: (this.params.platformView as HatomPlayerPlatformView).playerId.toString(),
      type: XComponentType.TEXTURE,
      libraryname: 'playersdk'
    })
    .onLoad((context?: object) => {
      let tempView = this.params.platformView as HatomPlayerPlatformView;
      let view = HatomPlayerViewFactory.views.get(tempView.playerId);
      if (view) {
        console.info("PlayerComponent XComponent onLoad for playerId: " + view.playerId);
        // Mark surface as ready
        view.surfaceReady = true;
        // Check if start() was deferred before the PlatformView existed (global pending set)
        const inGlobalPending = FlutterHatomplayerPlugin.pendingStartSet.has(view.playerId);
        if (inGlobalPending) {
          console.info("PlayerComponent XComponent onLoad: executing globalPending start for playerId: " + view.playerId);
          FlutterHatomplayerPlugin.pendingStartSet.delete(view.playerId);
          playerSDK.start(view.playerId.toString());
        } else if (view.pendingStart) {
          // start() was called after PlatformView created but before onLoad
          console.info("PlayerComponent XComponent onLoad: executing pending start for playerId: " + view.playerId);
          view.pendingStart = false;
          playerSDK.start(view.playerId.toString());
        }
      } else {
        console.warn("PlayerComponent onLoad: view not found in views map for playerId: " + tempView.playerId);
      }
    })
    .onDestroy(() => {
      let tempView = this.params.platformView as HatomPlayerPlatformView;
      let view = HatomPlayerViewFactory.views.get(tempView.playerId);
      if (view) {
        console.info("PlayerComponent XComponent onDestroy for playerId: " + view.playerId);
        view.surfaceReady = false;
        view.pendingStart = false;
      }
    })
    .onAreaChange((oldValue: Area, newValue: Area) => {
      let tempView = this.params.platformView as HatomPlayerPlatformView;
      let view = HatomPlayerViewFactory.views.get(tempView.playerId);
      if (view) {
        console.info("PlayerComponent XComponent onAreaChange for playerId: " + view.playerId + 
          ", width: " + newValue.width + ", height: " + newValue.height);
      }
    })
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
  }
}

@Builder
function PlayerViewBuilder(params: Params) {
  PlayerComponent({ params: params })
}
