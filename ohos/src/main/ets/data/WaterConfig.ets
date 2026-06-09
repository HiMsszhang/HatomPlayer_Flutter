/**
 *  水印配置，为方便转json，创建一个实体类
 */
export class WaterConfig {
  isWaterTrans: number = 1
  userWaterContent: string[] = []
  waterOffset: WaterOffset[] = []
  waterFontColor: WaterFontColor = new WaterFontColor()
  waterFontWidth: number = 10
  waterFontHeight: number = 10
  waterTransparent: number = 80
  waterRotateAngle: number = 0
}

export class WaterOffset {
  OffsetX: number = -1
  OffsetY: number = -1

  constructor(x: number, y: number) {
    this.OffsetX = x
    this.OffsetY = y
  }
}

export class WaterFontColor {
  colorR: number = 255
  colorG: number = 255
  colorB: number = 255
}