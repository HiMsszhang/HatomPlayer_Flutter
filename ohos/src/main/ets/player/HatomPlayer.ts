import { HashMap } from '@kit.ArkTS'
import { PlayResult } from '../data/PlayResult'
import playerSDK from 'libplayersdk.so'
import { PlayConfig } from '../data/PlayConfig'
import { Quality } from '../data/Quality'

/**
 * 播放器，单例模式
 */
export class HatomPlayer {
  //播放参数key
  public static HEADER_TOKEN = "token"
  public static HEADER_START_TIME = "startTime"
  public static HEADER_END_TIME = "endTime"

  private static _ins: HatomPlayer

  private constructor() {
  }

  public static get instance() {
    if (!this._ins) {
      this._ins = new HatomPlayer()
    }
    return this._ins
  }

  private playStatusMap = new HashMap<string, PlayStatusCallback>()
  private formatEndMap = new HashMap<string, FormatEndCallback>()
  private talkStatusMap = new HashMap<string, PlayStatusCallback>()

  /**
   * 初始化SDK
   */
  public static init() {
    playerSDK.init()
  }

  /**
   * 设置播放参数
   * @param windowId
   * @param url
   * @param playHeader
   */
  public setDataSource(windowId: string, url: string, playHeader: HashMap<string, string>) {
    playerSDK.setDataSource(windowId, url, playHeader)
  }

  /**
   * 设置对讲参数
   * @param windowId
   * @param url
   * @param playHeader
   */
  public setVoiceTalkDataSource(windowId: string, url: string, playHeader: HashMap<string, string>) {
    playerSDK.setVoiceDataSource(windowId, url, playHeader)
  }

  /**
   * 设置播放配置
   * @param windowId
   * @param config
   */
  public setPlayConfig(windowId: string, config: PlayConfig) {
    playerSDK.setPlayConfig(windowId, config)
  }

  /**
   * 开始播放
   * @param windowId
   */
  public start(windowId: string) {
    playerSDK.start(windowId)
  }

  /**
   * 停止播放
   * @param windowId
   */
  public stop(windowId: string) {
    playerSDK.stop(windowId)
  }

  /**
   * 播放本地文件
   * @param windowId
   * @param filePath
   */
  public playFile(windowId: string, filePath: string) {
    playerSDK.playFile(windowId, filePath)
  }

  /**
   * 开启对讲
   * @param windowId
   */
  public startVoiceTalk(windowId: string) {
    playerSDK.startVoiceTalk(windowId)
  }

  /**
   * 停止对讲
   * @param windowId
   */
  public stopVoiceTalk(windowId: string) {
    playerSDK.stopVoiceTalk(windowId)
  }


  /**
   * 添加播放状态回调
   * @param windowId 窗口id
   * @param callback 回调
   */
  public addPlayStatusCallback(windowId: string, callback: PlayStatusCallback) {
    this.playStatusMap.set(windowId, callback)
    playerSDK.setPlayStatusCallback(windowId, this)
  }

  public removePlayStatusCallback(windowId: string) {
    this.playStatusMap.remove(windowId)
  }

  /**
   * 添加转码结束回调
   * @param windowId 窗口id
   * @param callback 回调
   */
  public addFormatEndCallback(windowId: string, callback: FormatEndCallback) {
    this.formatEndMap.set(windowId, callback)
    playerSDK.setFormatEndCallback(windowId, this)
  }

  public removeFormatEndCallback(windowId: string) {
    this.formatEndMap.remove(windowId)
  }

  public addTalkStatusCallback(windowId: string, callback: PlayStatusCallback) {
    this.talkStatusMap.set(windowId, callback)
    playerSDK.setTalkStatusCallback(windowId, this)
  }

  public removeTalkStatusCallback(windowId: string) {
    this.talkStatusMap.remove(windowId)
  }

  /**
   * 回调状态,napi调用这个方法
   * @param windowId
   */
  public formatEndCallback(array: string[]) {
    let windowId = array[0]
    console.log("formatEndCallback windowId:" + windowId)
    if (!this.formatEndMap.hasKey(windowId)) {
      return
    }
    let callback: FormatEndCallback = this.formatEndMap.get(windowId)
    callback()
  }

  /**
   * 回调状态,napi调用这个方法
   * @param windowId
   * @param status
   * @param errorCode
   */
  public playStatusCallback(array: string[]) {
    let windowId = array[0]
    let status = array[1]
    let errorCode = array[2]
    console.log("windowId:" + windowId + " ,status:" + status + " ,errorCode:" + errorCode)
    if (!this.playStatusMap.hasKey(windowId)) {
      return
    }
    let callback: PlayStatusCallback = this.playStatusMap.get(windowId)
    callback(this.statusToResult(status), errorCode)
  }

  /**
   * 回调状态,napi调用这个方法
   * @param windowId
   * @param status
   * @param errorCode
   */
  public talkStatusCallback(array: string[]) {
    let windowId = array[0]
    let status = array[1]
    let errorCode = array[2]
    console.log("windowId:" + windowId + " ,status:" + status + " ,errorCode:" + errorCode)
    if (!this.talkStatusMap.hasKey(windowId)) {
      return
    }
    let callback: PlayStatusCallback = this.talkStatusMap.get(windowId)
    callback(this.statusToResult(status), errorCode)
  }

  /**
   * 抓图
   * @param windowId
   * @param filePath
   */
  public screenshot(windowId: string, filePath: string) {
    playerSDK.screenshot(windowId, filePath)
  }

  /**
   * 开始本地录像
   * @param windowId
   * @param filePath
   * @returns
   */
  public startRecord(windowId: string, filePath: string) {
    return playerSDK.startRecord(windowId, filePath)
  }

  /**
   * 开始本地录像(转码)
   * @param windowId
   * @param filePath
   * @returns
   */
  public startRecordAndConvert(windowId: string, filePath: string) {
    return playerSDK.startRecordAndConvert(windowId, filePath)
  }

  /**
   * 停止本地录像
   * @param windowId
   * @returns
   */
  public stopRecord(windowId: string) {
    return playerSDK.stopRecord(windowId)
  }

  /**
   * 暂停播放
   * @param windowId
   */
  public pause(windowId: string) {
    playerSDK.pause(windowId)
  }

  /**
   * 恢复播放
   * @param windowId
   */
  public resume(windowId: string) {
    playerSDK.resume(windowId)
  }

  /**
   * 暂停播放
   * @param windowId
   */
  public enableAudio(windowId: string, isOpen: boolean) {
    return playerSDK.enableAudio(windowId, isOpen)
  }

  /**
   * 获取本地文件总时长
   * @param windowId
   * @returns
   */
  public getTotalTime(windowId: string): number {
    return playerSDK.getTotalTime(windowId)
  }

  /**
   * 获取已播放的时间
   * @param windowId
   * @returns
   */
  public getPlayedTime(windowId: string): number {
    return playerSDK.getPlayedTime(windowId)
  }

  /**
   * 获取总流量
   * @param windowId
   * @returns 字节数
   */
  public getTotalTraffic(windowId: string): number {
    return playerSDK.getTotalTraffic(windowId)
  }

  /**
   * 获取回放时当前的时间
   * @param windowId
   * @returns 时间戳
   */
  public getOSDTime(windowId: string): number {
    return playerSDK.getOSDTime(windowId)
  }

  /**
   * 获取当前的帧率
   * @param windowId
   * @returns 当前的帧率
   */
  public getFrameRate(windowId: string): number {
    return playerSDK.getFrameRate(windowId)
  }

  /**
   * 设置预期帧率
   * @param windowId
   * @param rate
   * @returns
   */
  public setExpectFrameRate(windowId: string, rate: number): void {
    return playerSDK.setExpectFrameRate(windowId, rate)
  }

  /**
   * 设置解码线程数量
   * @param windowId
   * @param threadNum
   * @returns
   */
  public setDecodeThreadNum(windowId: string, threadNum: number): void {
    return playerSDK.setDecodeThreadNum(windowId, threadNum)
  }

  /**
   * 切换码流
   * @param windowId
   * @param quality
   * @returns
   */
  public changeStream(windowId: string, quality: Quality) {
    return playerSDK.changeStream(windowId, quality)
  }

  /**
   * 拖动时间后播放
   * @param windowId
   * @param seekTime
   */
  public seekPlayback(windowId: string, seekTime: string) {
    playerSDK.seekPlayback(windowId, seekTime)
  }

  /**
   * 拖动时间后播放
   * @param windowId
   * @param seekTime
   */
  public setPlaybackSpeed(windowId: string, speed: number) {
    playerSDK.setPlaybackSpeed(windowId, speed)
  }

  /**
   * 设置文件播放进度
   * @param windowId
   * @param scale
   * @returns
   */
  public setCurrentFrame(windowId: string, scale: number): number {
    if (scale < 0) {
      scale = 0
    } else if (scale > 1) {
      scale = 1
    }
    return playerSDK.setCurrentFrame(windowId, scale)
  }

  /**
   * 文件模式下开始转换文件
   * @param windowId
   * @param filePath
   * @param targetPath
   * @param ttfPath
   */
  public startTransFile(windowId: string, filePath: string, targetPath: string, ttfPath: string): boolean {
    return playerSDK.startTransFile(windowId, filePath, targetPath, ttfPath)
  }

  /**
   * 文件模式下开始转换文件（不转码私有数据，直接转封装）
   * @param windowId
   * @param filePath
   * @param targetPath
   */
  public startTransFileNoPrivate(windowId: string, filePath: string, targetPath: string): boolean {
    return playerSDK.startTransFileNoPrivate(windowId, filePath, targetPath)
  }

  /**
   * 文件模式下获取转换进度
   * @param windowId
   */
  public getProgress(windowId: string): number {
    return playerSDK.getProgress(windowId)
  }

  /**
   * 停止转换
   * @param windowId
   */
  public stopTrans(windowId: string): boolean {
    return playerSDK.stopTrans(windowId)
  }

  /**
   * 销毁转换
   * @param windowId
   */
  public destroyTrans(windowId: string): boolean {
    return playerSDK.destroyTrans(windowId)
  }

  /**
   * 开启电子放大
   * @returns
   */
  public openDigitalZoom(windowId: string, oRect: number[], curRect: number[]): number {
    return playerSDK.openDigitalZoom(windowId, oRect, curRect)
  }

  /**
   * 关闭电子放大
   * @returns
   */
  public closeDigitalZoom(windowId: string): number {
    return playerSDK.closeDigitalZoom(windowId)
  }


  /**
   * 将c++中的int状态转为枚举状态
   * @param status
   * @returns
   */
  private statusToResult(status: string) {
    let result = PlayResult.SUCCESS
    switch (status) {
      case "0":
        result = PlayResult.SUCCESS
        break
      case "1":
        result = PlayResult.FAILED
        break
      case "2":
        result = PlayResult.EXCEPTION
        break
      case "3":
        result = PlayResult.FINISH
        break
    }
    return result
  }
}

type PlayStatusCallback = (result: PlayResult, errorCode: string) => void
type FormatEndCallback = () => void
