import { BinaryMessenger, MessageCodec, StandardMessageCodec } from '@ohos/flutter_ohos';
import PlatformViewFactory from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformViewFactory';
import PlatformView from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformView';
import common from '@ohos.app.ability.common';
import { HatomPlayerPlatformView } from './HatomPlayerPlatformView';

export class HatomPlayerViewFactory extends PlatformViewFactory {
  public static views: Map<number, HatomPlayerPlatformView> = new Map();

  constructor() {
    super(StandardMessageCodec.INSTANCE);
  }

  public create(context: common.Context, viewId: number, args: ESObject): PlatformView {
    let playerId: number = 0;
    let width: number = 0;
    let height: number = 0;
    console.log("HatomPlayerViewFactory create args type: " + (typeof args) + ", isMap: " + (args instanceof Map));
    if (args) {
      if (args instanceof Map) {
        if (args.has('playerId')) {
          playerId = args.get('playerId') as number;
        } else if (args.has("playerId")) {
          playerId = args.get("playerId") as number;
        }
        if (args.has('width')) {
          width = args.get('width') as number;
        }
        if (args.has('height')) {
          height = args.get('height') as number;
        }
      } else if (typeof args === 'object') {
        const record = args as Record<string, ESObject>;
        if (record['playerId'] !== undefined) {
          playerId = record['playerId'] as number;
        } else if (record.playerId !== undefined) {
          playerId = record.playerId as number;
        }
        if (record['width'] !== undefined) {
          width = record['width'] as number;
        } else if (record.width !== undefined) {
          width = record.width as number;
        }
        if (record['height'] !== undefined) {
          height = record['height'] as number;
        } else if (record.height !== undefined) {
          height = record.height as number;
        }
      }
    }
    console.log("HatomPlayerViewFactory parsed playerId: " + playerId + ", width: " + width + ", height: " + height);
    let view = new HatomPlayerPlatformView(context, viewId, playerId, width, height);
    HatomPlayerViewFactory.views.set(playerId, view);
    return view;
  }
}
