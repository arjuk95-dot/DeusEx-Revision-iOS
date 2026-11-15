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
 def test_diagnostic_removed_but_options_refresh(self):
  s=(ROOT/"DXEngine/Render/RenderSubsystem.cpp").read_text()
  self.assertNotIn("renderedFPS",s)
  self.assertIn("DXEUpdateMobileUI",s)
 def test_fixed_native_policy_and_no_extra_options(self):
  s=(ROOT/"ports/ios/MainIOS.mm").read_text()
  self.assertIn('settings.Performance.RenderScale = 1.f;',s)
  for old in ('DXEOptionsButton', 'DXEChooseLaunchScale', 'RenderFPSCap', 'RenderScaleChoice', '@"Options"', 'Rendering options'):
   self.assertNotIn(old,s)
  self.assertIn('done.hidden = !IOSTouch::IsEditing()',s)
  self.assertIn('finishEditing',s)
  engine=(ROOT/"DXEngine/Engine.cpp").read_text()
  self.assertNotIn('TakeScaleRequest()',engine)

 def test_source_provenance_packaged(self):
  s=(ROOT/'ports/ios/build.sh').read_text()
  self.assertIn("info['DXESourceCommit'] = sys.argv[2]",s)
  self.assertIn('rev-parse HEAD',s)
