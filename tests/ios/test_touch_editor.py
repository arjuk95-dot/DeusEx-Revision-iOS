from pathlib import Path
import unittest,shutil,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
class TouchEditor(unittest.TestCase):
 def test_compiled_editor_ownership(self):
  compiler=shutil.which("clang++") or shutil.which("g++")
  if not compiler:self.skipTest("Host C++ unavailable; compiled in Mac CI")
  with tempfile.TemporaryDirectory() as tmp:
   exe=Path(tmp)/"editor"
   subprocess.run([compiler,"-std=c++17",str(ROOT/'tests/ios/touch_editor.cpp'),'-o',str(exe)],check=True)
   subprocess.run([str(exe)],check=True)
 def test_saved_layout_is_separate(self):
  s=(ROOT/'ports/ios/MainIOS.mm').read_text();self.assertIn('mobile-touch-layout.txt',s)
  s=(ROOT/'DXWidgets/src/window/sdl3/ios_touch_state.h').read_text();self.assertIn('std::isfinite',s);self.assertIn('std::rename',s)
