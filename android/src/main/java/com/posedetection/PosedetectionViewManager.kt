package com.posedetection

import android.graphics.Color
import com.facebook.react.module.annotations.ReactModule
import com.facebook.react.uimanager.SimpleViewManager
import com.facebook.react.uimanager.ThemedReactContext
import com.facebook.react.uimanager.ViewManagerDelegate
import com.facebook.react.uimanager.annotations.ReactProp
import com.facebook.react.viewmanagers.PosedetectionViewManagerInterface
import com.facebook.react.viewmanagers.PosedetectionViewManagerDelegate

@ReactModule(name = PosedetectionViewManager.NAME)
class PosedetectionViewManager : SimpleViewManager<PosedetectionView>(),
  PosedetectionViewManagerInterface<PosedetectionView> {
  private val mDelegate: ViewManagerDelegate<PosedetectionView>

  init {
    mDelegate = PosedetectionViewManagerDelegate(this)
  }

  override fun getDelegate(): ViewManagerDelegate<PosedetectionView>? {
    return mDelegate
  }

  override fun getName(): String {
    return NAME
  }

  public override fun createViewInstance(context: ThemedReactContext): PosedetectionView {
    return PosedetectionView(context)
  }

  @ReactProp(name = "color")
  override fun setColor(view: PosedetectionView?, color: Int?) {
    view?.setBackgroundColor(color ?: Color.TRANSPARENT)
  }

  companion object {
    const val NAME = "PosedetectionView"
  }
}
