/**
 * 播放结果
 */
export enum PlayResult {
  SUCCESS, //成功
  FAILED, //失败
  EXCEPTION, //异常
  FINISH //结束
}

/**
 * 播放状态枚举
 */
export enum PlayStatus {
  /*闲置状态,彻底释放*/
  IDLE,
  /*正在加载中状态*/
  LOADING,
  /*播放状态*/
  PLAYING,
  /*失败状态*/
  FAIL,
  /*临时停止，有可能再次播放*/
  STOP
}