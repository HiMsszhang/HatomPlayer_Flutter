/**
 * 播放设置
 */
export class PlayConfig {
  fetchStreamType = 0; // 取流方式 0-hpsclient 1-HcNet设备直连 2-npclient
  hardDecode: boolean = false; // 解码方式 true-硬解，false-软解
  privateData: boolean = true; // 智能信息 true-显示  false-不显示
  timeout: number = 20; // 取流超时时间，默认20s，单位秒
  secretKey: string = ''; // 解码秘钥
  waterOpen: boolean = false; // 开启水印
  waterJson: string = ''; // 水印信息字段
  useSysAEC: boolean = true; // 使用系统消除回声方式
  ttfPath: string = ""; // 字体库路径
  writePlayData: boolean = false; // 保存播放的流
  openPlayerLog: boolean = false; // 开启播放日志
  playLogPath: string = ''; //播放日志存储路径
}