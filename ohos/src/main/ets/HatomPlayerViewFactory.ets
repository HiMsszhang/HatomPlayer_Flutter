import { BinaryMessenger, MessageCodec, StandardMessageCodec } from '@ohos/flutter_ohos';
import PlatformViewFactory from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformViewFactory';
import PlatformView from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformView';
import common from '@ohos.app.ability.common';
import { HatomPlayerPlatformView } from './HatomPlayerPlatformView';

export class HatomPlayerViewFactory extends PlatformViewFactory {
  constructor() {
    super(StandardMessageCodec.INSTANCE);
  }

  public create(context: common.Context, viewId: number, args: ESObject): PlatformView {
    let playerId: number = 0;
    console.log("HatomPlayerViewFactory create args type: " + (typeof args) + ", isMap: " + (args instanceof Map));
    if (args) {
      if (args instanceof Map) {
        if (args.has('playerId')) {
          playerId = args.get('playerId') as number;
        } else if (args.has("playerId")) {
          playerId = args.get("playerId") as number;
        }
      } else if (typeof args === 'object') {
        const record = args as Record<string, ESObject>;
        if (record['playerId'] !== undefined) {
          playerId = record['playerId'] as number;
        } else if (record.playerId !== undefined) {
          playerId = record.playerId as number;
        }
      }
    }
    console.log("HatomPlayerViewFactory parsed playerId: " + playerId);
    return new HatomPlayerPlatformView(context, viewId, playerId);
  }
}
