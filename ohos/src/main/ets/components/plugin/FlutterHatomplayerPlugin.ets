import {
  FlutterPlugin,
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  BinaryMessenger,
  BasicMessageChannel,
  StandardMessageCodec
} from '@ohos/flutter_ohos';
import common from '@ohos.app.ability.common';
import { HashMap } from '@kit.ArkTS';
import fs from '@ohos.file.fs';

import { HatomPlayer } from '../../player/HatomPlayer';
import { PlayConfig } from '../../data/PlayConfig';
import { PlayResult } from '../../data/PlayResult';
import { Quality } from '../../data/Quality';
import { HatomPlayerViewFactory } from '../../HatomPlayerViewFactory';

interface PlayerEvent {
  event: string;
  error?: string;
  body?: string;
}

interface DartPlayConfig {
  fetchStreamType?: number;
  hardDecode?: boolean;
  privateData?: boolean;
  timeout?: number;
  secretKey?: string;
  waterOpen?: boolean;
  waterJson?: string;
  useSysAEC?: boolean;
  ttfPath?: string;
  writePlayData?: boolean;
  openPlayerLog?: boolean;
  playLogPath?: string;
}

/** FlutterHatomplayerPlugin **/
export default class FlutterHatomplayerPlugin implements FlutterPlugin, MethodCallHandler {
  private channel: MethodChannel | null = null;
  private binding: FlutterPluginBinding | null = null;
  private context: common.Context | null = null;
  private static playerCounter = 1;

  // Global set of playerIds whose start() was called before the PlatformView existed
  public static pendingStartSet: Set<number> = new Set<number>();

  // Track dynamic event message channels mapping by playerId
  private eventChannels: Map<number, BasicMessageChannel<PlayerEvent>> = new Map<number, BasicMessageChannel<PlayerEvent>>();

  getUniqueClassName(): string {
    return "FlutterHatomplayerPlugin";
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.binding = binding;
    this.context = binding.getApplicationContext();
    this.channel = new MethodChannel(binding.getBinaryMessenger(), "flutter_hatomplayer");
    this.channel.setMethodCallHandler(this);

    // Initialize HatomPlayer SDK once
    HatomPlayer.init();

    // Register XComponent PlatformView Factory
    binding.getPlatformViewRegistry().registerViewFactory(
      "flutter_hatomplayer_view_texture",
      new HatomPlayerViewFactory()
    );
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null);
    }
    this.binding = null;
    this.context = null;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    const method = call.method;
    
    switch (method) {
      case "initPlayer":
        this.initPlayer(call, result);
        break;
      case "setPlayConfig":
        this.setPlayConfig(call, result);
        break;
      case "setDataSource":
        this.setDataSource(call, result);
        break;
      case "setVoiceDataSource":
        this.setVoiceDataSource(call, result);
        break;
      case "start":
        console.log('FlutterHatomplayerPlugin: run Start');
        this.start(call, result);
        break;
      case "stop":
        this.stop(call, result);
        break;
      case "startVoiceTalk":
        this.startVoiceTalk(call, result);
        break;
      case "stopVoiceTalk":
        this.stopVoiceTalk(call, result);
        break;
      case "screenshoot":
        this.screenshoot(call, result);
        break;
      case "enableAudio":
        this.enableAudio(call, result);
        break;
      case "changeStream":
        this.changeStream(call, result);
        break;
      case "seekPlayback":
        this.seekPlayback(call, result);
        break;
      case "pause":
        this.pause(call, result);
        break;
      case "resume":
        this.resume(call, result);
        break;
      case "getPlaybackSpeed":
        this.getPlaybackSpeed(call, result);
        break;
      case "setPlaybackSpeed":
        this.setPlaybackSpeed(call, result);
        break;
      case "startRecord":
        this.startRecord(call, result);
        break;
      case "startRecordAndConvert":
        this.startRecordAndConvert(call, result);
        break;
      case "stopRecord":
        this.stopRecord(call, result);
        break;
      case "getTotalTraffic":
        this.getTotalTraffic(call, result);
        break;
      case "playFile":
        this.playFile(call, result);
        break;
      case "getTotalTime":
        this.getTotalTime(call, result);
        break;
      case "getPlayedTime":
        this.getPlayedTime(call, result);
        break;
      case "setCurrentFrame":
        this.setCurrentFrame(call, result);
        break;
      case "getOSDTime":
        this.getOSDTime(call, result);
        break;
      case "setDecodeThreadNum":
        this.setDecodeThreadNum(call, result);
        break;
      case "getFrameRate":
        this.getFrameRate(call, result);
        break;
      case "setExpectedFrameRate":
        this.setExpectedFrameRate(call, result);
        break;
      case "updateViewSize":
        this.updateViewSize(call, result);
        break;
      case "showVideoOverlay":
        this.showVideoOverlay(call, result);
        break;
      case "hideVideoOverlay":
        this.hideVideoOverlay(call, result);
        break;
      case "release":
        this.releasePlayer(call, result);
        break;
      default:
        result.notImplemented();
    }
  }

  // ==================== Platform Method Call Actions ====================

  private initPlayer(call: MethodCall, result: MethodResult): void {
    try {
      const configMap = call.argument("config") as DartPlayConfig;
      const headersMap = call.argument("headers") as Record<string, string>;
      const urlPath = call.argument("path") as string;

      console.info("FlutterHatomplayerPlugin: initPlayer start");
      console.info("FlutterHatomplayerPlugin: urlPath = " + urlPath);
      console.info("FlutterHatomplayerPlugin: configMap = " + JSON.stringify(configMap));
      console.info("FlutterHatomplayerPlugin: headersMap type = " + (typeof headersMap));

      if (!urlPath) {
        console.warn("FlutterHatomplayerPlugin: urlPath is empty or null!");
        result.success(-1);
        return;
      }

      // Generate unique player ID
      const playerId = FlutterHatomplayerPlugin.playerCounter++;
      const windowId = playerId.toString();
      console.info("FlutterHatomplayerPlugin: generated playerId = " + playerId + ", windowId = " + windowId);

      // Configure player configurations
      const playConfig = this.convert2PlayConfig(configMap);
      HatomPlayer.instance.setPlayConfig(windowId, playConfig);

      // Configure data source
      const headersHashMap = this.convertMapToHashMap(headersMap);
      HatomPlayer.instance.setDataSource(windowId, urlPath, headersHashMap);

      // Construct dynamic message channel for event transmission
      if (this.binding) {
        const messageChannel = new BasicMessageChannel<PlayerEvent>(
          this.binding.getBinaryMessenger(),
          `flutter_hatomplayer:player@${playerId}`,
          StandardMessageCodec.INSTANCE
        );
        this.eventChannels.set(playerId, messageChannel);

        // Bind play status callbacks
        HatomPlayer.instance.addPlayStatusCallback(windowId, (playResult: PlayResult, errorCode: string) => {
          switch (playResult) {
            case PlayResult.SUCCESS:
              messageChannel.send({ event: "onPlaySuccess" });
              break;
            case PlayResult.FAILED:
              messageChannel.send({ event: "onPlayError", error: errorCode });
              break;
            case PlayResult.EXCEPTION:
              messageChannel.send({ event: "onUnknown", body: errorCode });
              break;
            case PlayResult.FINISH:
              messageChannel.send({ event: "onPlayFinish" });
              break;
          }
        });

        // Bind voice talk status callbacks
        HatomPlayer.instance.addTalkStatusCallback(windowId, (playResult: PlayResult, errorCode: string) => {
          switch (playResult) {
            case PlayResult.SUCCESS:
              messageChannel.send({ event: "onTalkSuccess" });
              break;
            case PlayResult.FAILED:
              messageChannel.send({ event: "onTalkError", error: errorCode });
              break;
            case PlayResult.EXCEPTION:
              messageChannel.send({ event: "onTalkError", body: errorCode });
              break;
          }
        });
      }

      result.success(playerId);
    } catch (e) {
      result.success(-1);
    }
  }

  private setPlayConfig(call: MethodCall, result: MethodResult): void {
    try {
      const configMap = call.argument("config") as DartPlayConfig;
      const playerId = call.argument("playerHashValue") as number;
      const playConfig = this.convert2PlayConfig(configMap);
      
      HatomPlayer.instance.setPlayConfig(playerId.toString(), playConfig);
      result.success(0); // RESULT_SUCCESS
    } catch (e) {
      result.success(-1); // RESULT_FAIL
    }
  }

  private setDataSource(call: MethodCall, result: MethodResult): void {
    try {
      const headersMap = call.argument("headers") as Record<string, string>;
      const urlPath = call.argument("path") as string;
      const playerId = call.argument("playerHashValue") as number;

      if (urlPath) {
        const headersHashMap = this.convertMapToHashMap(headersMap);
        HatomPlayer.instance.setDataSource(playerId.toString(), urlPath, headersHashMap);
        result.success(0);
      } else {
        result.success(-1);
      }
    } catch (e) {
      result.success(-1);
    }
  }

  private setVoiceDataSource(call: MethodCall, result: MethodResult): void {
    try {
      const headersMap = call.argument("headers") as Record<string, string>;
      const urlPath = call.argument("path") as string;
      const playerId = call.argument("playerHashValue") as number;

      if (urlPath) {
        const headersHashMap = this.convertMapToHashMap(headersMap);
        HatomPlayer.instance.setVoiceTalkDataSource(playerId.toString(), urlPath, headersHashMap);
        result.success(0);
      } else {
        result.success(-1);
      }
    } catch (e) {
      result.success(-1);
    }
  }

  private start(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const view = HatomPlayerViewFactory.views.get(playerId);
      if (!view) {
        // PlatformView not yet created; add to global pending set so onLoad will start it
        console.info("FlutterHatomplayerPlugin: PlatformView not yet created for playerId=" + playerId + ", adding to pendingStartSet");
        FlutterHatomplayerPlugin.pendingStartSet.add(playerId);
        result.success(0);
      } else if (!view.surfaceReady) {
        // XComponent surface not yet loaded; defer actual SDK start to onLoad callback
        console.info("FlutterHatomplayerPlugin: XComponent surface not ready for playerId=" + playerId + ", deferring start to onLoad");
        view.pendingStart = true;
        result.success(0);
      } else {
        // Surface is already ready; start immediately
        console.info("FlutterHatomplayerPlugin: XComponent surface ready for playerId=" + playerId + ", starting now");
        HatomPlayer.instance.start(playerId.toString());
        result.success(0);
      }
    } catch (e) {
      result.success(-1);
    }
  }

  private stop(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      HatomPlayer.instance.stop(playerId.toString());
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private startVoiceTalk(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      HatomPlayer.instance.startVoiceTalk(playerId.toString());
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private stopVoiceTalk(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      HatomPlayer.instance.stopVoiceTalk(playerId.toString());
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private screenshoot(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      
      if (!this.context) {
        result.success(-1);
        return;
      }

      // Generate a temporary file path inside the app cache
      const tempPath = this.context.cacheDir + "/temp_screenshot_" + Date.now() + ".jpg";
      HatomPlayer.instance.screenshot(playerId.toString(), tempPath);

      // Check if file exists, then read bytes into an ArrayBuffer synchronously
      if (fs.accessSync(tempPath)) {
        let file = fs.openSync(tempPath, fs.OpenMode.READ_ONLY);
        let stat = fs.statSync(file.fd);
        let buf = new ArrayBuffer(stat.size);
        fs.readSync(file.fd, buf);
        fs.closeSync(file);
        fs.unlinkSync(tempPath); // Clean up temp file

        result.success(buf);
      } else {
        result.success(-1);
      }
    } catch (e) {
      result.success(-1);
    }
  }

  private enableAudio(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const enable = call.argument("enable") as boolean;
      const enabled: boolean = HatomPlayer.instance.enableAudio(playerId.toString(), enable) as boolean;
      
      result.success(enabled ? 0 : -1);
    } catch (e) {
      result.success(-1);
    }
  }

  private changeStream(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const qualityType = call.argument("qualityType") as number;
      
      let quality = Quality.SUB_STREAM_STANDARD;
      switch (qualityType) {
        case 0:
          quality = Quality.MAIN_STREAM_HIGH;
          break;
        case 1:
          quality = Quality.SUB_STREAM_STANDARD;
          break;
        case 2:
          quality = Quality.SUB_STREAM_LOW;
          break;
        case 3:
          quality = Quality.STREAM_SUPER_CLEAR;
          break;
      }
      
      const success: boolean = HatomPlayer.instance.changeStream(playerId.toString(), quality) as boolean;
      result.success(success ? 0 : -1);
    } catch (e) {
      result.success(-1);
    }
  }

  private seekPlayback(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const seekTime = call.argument("seekTime") as string;
      HatomPlayer.instance.seekPlayback(playerId.toString(), seekTime);
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private pause(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      HatomPlayer.instance.pause(playerId.toString());
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private resume(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      HatomPlayer.instance.resume(playerId.toString());
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private getPlaybackSpeed(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      // Note: OpenHarmony wrapper uses simple speed numbers, so we return it directly
      // Adjust standard playbackSpeed value or returning 1 for default.
      // napi speed is set via HatomPlayer.setPlaybackSpeed(windowId, speed).
      // We will assume 1 as normal for this query
      result.success(1);
    } catch (e) {
      result.success(-1);
    }
  }

  private setPlaybackSpeed(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const speed = call.argument("speed") as number;
      HatomPlayer.instance.setPlaybackSpeed(playerId.toString(), speed);
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private startRecord(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const mediaFilePath = call.argument("mediaFilePath") as string;
      const status: boolean = HatomPlayer.instance.startRecord(playerId.toString(), mediaFilePath) as boolean;
      result.success(status ? 0 : -1);
    } catch (e) {
      result.success(-1);
    }
  }

  private startRecordAndConvert(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const mediaFilePath = call.argument("mediaFilePath") as string;
      const status: boolean = HatomPlayer.instance.startRecordAndConvert(playerId.toString(), mediaFilePath) as boolean;
      result.success(status ? 0 : -1);
    } catch (e) {
      result.success(-1);
    }
  }

  private stopRecord(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const status: boolean = HatomPlayer.instance.stopRecord(playerId.toString()) as boolean;
      result.success(status ? 0 : -1);
    } catch (e) {
      result.success(-1);
    }
  }

  private getTotalTraffic(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const bytes = HatomPlayer.instance.getTotalTraffic(playerId.toString());
      result.success(bytes);
    } catch (e) {
      result.success(-1);
    }
  }

  private playFile(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const path = call.argument("path") as string;
      HatomPlayer.instance.playFile(playerId.toString(), path);
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private getTotalTime(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const time = HatomPlayer.instance.getTotalTime(playerId.toString());
      result.success(time);
    } catch (e) {
      result.success(-1);
    }
  }

  private getPlayedTime(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const time = HatomPlayer.instance.getPlayedTime(playerId.toString());
      result.success(time);
    } catch (e) {
      result.success(-1);
    }
  }

  private setCurrentFrame(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const scale = call.argument("scale") as number;
      const frame = HatomPlayer.instance.setCurrentFrame(playerId.toString(), scale);
      result.success(frame);
    } catch (e) {
      result.success(-1);
    }
  }

  private getOSDTime(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const osdTime = HatomPlayer.instance.getOSDTime(playerId.toString());
      result.success(Math.floor(osdTime / 1000));
    } catch (e) {
      result.success(-1);
    }
  }

  private setDecodeThreadNum(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const threadNum = call.argument("threadNum") as number;
      HatomPlayer.instance.setDecodeThreadNum(playerId.toString(), threadNum);
      result.success(threadNum);
    } catch (e) {
      result.success(-1);
    }
  }

  private getFrameRate(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const rate = HatomPlayer.instance.getFrameRate(playerId.toString());
      result.success(rate);
    } catch (e) {
      result.success(-1);
    }
  }

  private setExpectedFrameRate(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const frameRate = call.argument("frameRate") as number;
      HatomPlayer.instance.setExpectFrameRate(playerId.toString(), frameRate);
      result.success(frameRate);
    } catch (e) {
      result.success(-1);
    }
  }

  private releasePlayer(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerHashValue") as number;
      const windowId = playerId.toString();
      
      HatomPlayer.instance.stop(windowId);
      HatomPlayer.instance.removePlayStatusCallback(windowId);
      HatomPlayer.instance.removeTalkStatusCallback(windowId);
      
      this.eventChannels.delete(playerId);
      
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }

  private updateViewSize(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerId") as number;
      const width = call.argument("width") as number;
      const height = call.argument("height") as number;
      console.info("FlutterHatomplayerPlugin: updateViewSize playerId = " + playerId + ", width = " + width + ", height = " + height);
      
      const view = HatomPlayerViewFactory.views.get(playerId);
      if (view) {
        view.updateSize(width, height);
        result.success(0);
      } else {
        console.warn("FlutterHatomplayerPlugin: updateViewSize - view not found for playerId = " + playerId);
        result.success(-1);
      }
    } catch (e) {
      console.error("FlutterHatomplayerPlugin: updateViewSize error: " + e);
      result.success(-1);
    }
  }

  private showVideoOverlay(call: MethodCall, result: MethodResult): void {
    try {
      const playerId = call.argument("playerId") as number;
      const x = call.argument("x") as number;
      const y = call.argument("y") as number;
      const width = call.argument("width") as number;
      const height = call.argument("height") as number;
      console.info("FlutterHatomplayerPlugin: showVideoOverlay playerId=" + playerId
        + " x=" + x + " y=" + y + " w=" + width + " h=" + height);
      // Publish overlay params to AppStorage so Index.ets ArkUI layer can render the overlay
      AppStorage.setOrCreate<number>("videoOverlay_playerId", playerId);
      AppStorage.setOrCreate<number>("videoOverlay_x", x);
      AppStorage.setOrCreate<number>("videoOverlay_y", y);
      AppStorage.setOrCreate<number>("videoOverlay_width", width);
      AppStorage.setOrCreate<number>("videoOverlay_height", height);
      AppStorage.setOrCreate<boolean>("videoOverlay_visible", true);
      result.success(0);
    } catch (e) {
      console.error("FlutterHatomplayerPlugin: showVideoOverlay error: " + e);
      result.success(-1);
    }
  }

  private hideVideoOverlay(call: MethodCall, result: MethodResult): void {
    try {
      console.info("FlutterHatomplayerPlugin: hideVideoOverlay");
      AppStorage.setOrCreate<boolean>("videoOverlay_visible", false);
      result.success(0);
    } catch (e) {
      result.success(-1);
    }
  }


  // ==================== Conversions Helpers ====================

  private convert2PlayConfig(map: ESObject): PlayConfig {
    const playConfig = new PlayConfig();
    if (map) {
      if (map instanceof Map) {
        if (map.has('fetchStreamType')) playConfig.fetchStreamType = map.get('fetchStreamType') as number;
        if (map.has('hardDecode')) playConfig.hardDecode = map.get('hardDecode') as boolean;
        if (map.has('privateData')) playConfig.privateData = map.get('privateData') as boolean;
        if (map.has('timeout')) playConfig.timeout = map.get('timeout') as number;
        if (map.has('secretKey')) playConfig.secretKey = map.get('secretKey') as string;
        if (map.has('waterOpen')) playConfig.waterOpen = map.get('waterOpen') as boolean;
        if (map.has('waterJson')) playConfig.waterJson = map.get('waterJson') as string;
        if (map.has('useSysAEC')) playConfig.useSysAEC = map.get('useSysAEC') as boolean;
        if (map.has('ttfPath')) playConfig.ttfPath = map.get('ttfPath') as string;
        if (map.has('writePlayData')) playConfig.writePlayData = map.get('writePlayData') as boolean;
        if (map.has('openPlayerLog')) playConfig.openPlayerLog = map.get('openPlayerLog') as boolean;
        if (map.has('playLogPath')) playConfig.playLogPath = map.get('playLogPath') as string;
      } else {
        const record = map as Record<string, ESObject>;
        if (record.fetchStreamType !== undefined) playConfig.fetchStreamType = record.fetchStreamType as number;
        if (record.hardDecode !== undefined) playConfig.hardDecode = record.hardDecode as boolean;
        if (record.privateData !== undefined) playConfig.privateData = record.privateData as boolean;
        if (record.timeout !== undefined) playConfig.timeout = record.timeout as number;
        if (record.secretKey !== undefined) playConfig.secretKey = record.secretKey as string;
        if (record.waterOpen !== undefined) playConfig.waterOpen = record.waterOpen as boolean;
        if (record.waterJson !== undefined) playConfig.waterJson = record.waterJson as string;
        if (record.useSysAEC !== undefined) playConfig.useSysAEC = record.useSysAEC as boolean;
        if (record.ttfPath !== undefined) playConfig.ttfPath = record.ttfPath as string;
        if (record.writePlayData !== undefined) playConfig.writePlayData = record.writePlayData as boolean;
        if (record.openPlayerLog !== undefined) playConfig.openPlayerLog = record.openPlayerLog as boolean;
        if (record.playLogPath !== undefined) playConfig.playLogPath = record.playLogPath as string;
      }
    }
    return playConfig;
  }

  private convertMapToHashMap(map: ESObject): HashMap<string, string> {
    const hashMap = new HashMap<string, string>();
    // Always pre-populate a safe default 32-character token fallback so it can never be empty or cause out-of-bounds crash
    hashMap.set("token", "token_placeholder_for_harmonyos_");
    console.info("FlutterHatomplayerPlugin: convertMapToHashMap started. Default token set.");
    if (map) {
      console.info("FlutterHatomplayerPlugin: convertMapToHashMap input map is not null. Is Map? " + (map instanceof Map));
      if (map instanceof Map) {
        map.forEach((value: ESObject, key: ESObject) => {
          if (key !== null && key !== undefined && value !== null && value !== undefined) {
            const keyStr: string = key.toString() as string;
            let valStr: string = value.toString() as string;
            console.info("FlutterHatomplayerPlugin: Map key = " + keyStr + ", value = " + valStr);
            if (keyStr === "token") {
              if (valStr === "" || valStr.trim() === "" || valStr.length < 32) {
                console.info("FlutterHatomplayerPlugin: Token is empty or too short. Replacing with placeholder.");
                valStr = "token_placeholder_for_harmonyos_";
              }
            }
            hashMap.set(keyStr, valStr);
          }
        });
      } else {
        const record = map as Record<string, Object>;
        const keys = Object.keys(record);
        console.info("FlutterHatomplayerPlugin: convertMapToHashMap keys = " + JSON.stringify(keys));
        for (const key of keys) {
          const val: Object | undefined = record[key];
          if (val !== null && val !== undefined) {
            let valStr = val.toString();
            console.info("FlutterHatomplayerPlugin: Record key = " + key + ", value = " + valStr);
            if (key === "token") {
              if (valStr === "" || valStr.trim() === "" || valStr.length < 32) {
                console.info("FlutterHatomplayerPlugin: Token is empty or too short. Replacing with placeholder.");
                valStr = "token_placeholder_for_harmonyos_";
              }
            }
            hashMap.set(key, valStr);
          }
        }
      }
    } else {
      console.info("FlutterHatomplayerPlugin: convertMapToHashMap input map is null or undefined.");
    }
    
    // Print final hashMap keys and values to ensure correct values
    console.info("FlutterHatomplayerPlugin: Final HashMap values:");
    const finalKeys = hashMap.keys();
    // In ArkTS / HarmonyOS NEXT, HashMap.keys() returns an IterableIterator. We can loop over it.
    for (const key of finalKeys) {
      console.info("FlutterHatomplayerPlugin:   " + key + " => " + hashMap.get(key));
    }
    return hashMap;
  }
}