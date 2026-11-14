from pathlib import Path
import unittest,shutil,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
class MenuSwipe(unittest.TestCase):
 def test_compiled_gesture(self):
  compiler=shutil.which("clang++") or shutil.which("g++")
  if not compiler:self.skipTest("C++17 run on Mac CI")
  with tempfile.TemporaryDirectory() as t:
   exe=Path(t)/"swipe"
   subprocess.run([compiler,"-std=c++17",str(ROOT/"tests/ios/menu_swipe.cpp"),"-o",str(exe)],check=True)
   subprocess.run([str(exe)],check=True)
 def test_scope(self):
  s=(ROOT/"DXEngine/Packages/Extension/Windows/TabGroup/URootWindow.cpp").read_text()
  self.assertIn('IsA("ClipWindow")',s)
  self.assertIn('clip->childVSize()>clip->areaVSize()',s)
  self.assertIn('MobileScrollClip=nullptr;MobileScrolling=false;return true;',s)
  self.assertIn('SetRootCursorPos(MobileStartX,MobileStartY)',s)
  self.assertIn('if(MobilePointerDown)MarkKey(IK_LeftMouse,false)',s)
  self.assertIn('std::max(0,clip->childVSize()-clip->areaVSize())',s)
if __name__=="__main__":unittest.main()
