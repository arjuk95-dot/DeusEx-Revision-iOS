import pathlib, unittest, subprocess, shutil, tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
class FramePacing(unittest.TestCase):
 def test_counter_and_caps_compiled(self):
  compiler=shutil.which("clang++") or shutil.which("g++")
  if not compiler: self.skipTest("C++ compiler unavailable on this host; runs on Mac CI")
  with tempfile.TemporaryDirectory() as tmp:
   exe=pathlib.Path(tmp)/"frame-pacing"
   subprocess.run([compiler,"-std=c++17",str(ROOT/"tests/ios/frame_pacing.cpp"),"-o",str(exe)],check=True)
   subprocess.run([str(exe)],check=True)
 def test_ios_cap_preserves_network_limit(self):
  s=(ROOT/"DXEngine/Engine.cpp").read_text()
  self.assertIn("IOSFramePacing::EffectiveCap(maxTickRate, IOSFramePacing::Cap())",s)
  self.assertIn("if (!LaunchInfo.dedicatedServer)",s)
 def test_completed_frame_counter(self):
  s=(ROOT/"DXEngine/Render/RenderSubsystem.cpp").read_text()
  self.assertLess(s.index("Device->Unlock(true)"),s.index("renderedFPS.Presented(completedUS)"))
 def test_native_selector_and_independent_persistence(self):
  s=(ROOT/"ports/ios/MainIOS.mm").read_text()
  for fragment in ('@selector(toggleCap)', 'UIControlEventTouchUpInside', 'DXE.Mobile.RenderFPSCap', 'safeAreaLayoutGuide', 'Render %@ FPS', '@[@60, @120]'):
   self.assertIn(fragment,s)
  self.assertNotIn('setObject:settings',s)

 def test_resolution_changes_use_engine_mailbox(self):
  ui=(ROOT/"ports/ios/MainIOS.mm").read_text()
  self.assertIn("@selector(longPressOptions:)",ui)
  for choice in ("Resolution 0.5x", "Resolution 0.67x", "Resolution 1x"):
   self.assertIn(choice,ui)
  self.assertIn("IOSFramePacing::ValidScaleChoice(savedScaleChoice)",ui)
  s=(ROOT/"DXEngine/Engine.cpp").read_text()
  start=s.index("void Engine::TickWindow()")
  tick=s[start:s.index("void Engine::OnWindowPaint()",start)]
  self.assertLess(tick.index("TakeScaleRequest()"),tick.index("GameWindow::ProcessEvents()"))
  self.assertIn("viewport->SetViewportRect",tick)
  self.assertIn("dxRootWindow->ResizeRoot()",tick)
  vk=(ROOT/"DXEngine/RenderDevice/Vulkan/VulkanRenderDevice.cpp").read_text()
  lock=vk[vk.index("void VulkanRenderDevice::Lock("):]
  self.assertLess(lock.index("Commands->WaitForFrame()"),lock.index("Textures->Scene.reset()"))

 def test_scale_prompt_precedes_engine_launch(self):
  s=(ROOT/"ports/ios/MainIOS.mm").read_text()
  self.assertLess(s.index("settings.Performance.RenderScale = DXEChooseLaunchScale"),s.index("return app.main"))
  self.assertIn('const int choices[] = {4,3,2}',s)
  self.assertIn('while (!chosen)',s)
  self.assertIn('runMode:NSDefaultRunLoopMode',s)
