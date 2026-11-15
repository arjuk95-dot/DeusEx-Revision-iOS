from pathlib import Path
import unittest
ROOT=Path(__file__).resolve().parents[2]
class DirectUITests(unittest.TestCase):
 def test_absolute_ui_transform(self):
  s=(ROOT/'DXEngine/Packages/Extension/Windows/TabGroup/URootWindow.cpp').read_text()
  self.assertIn('x*width/scale-UsedX',s)
  self.assertIn('y*height/scale-UsedY',s)
  self.assertIn('SetRootCursorPos(px,py)',s)
  self.assertIn('HUDObjectSlot',s)
  self.assertIn('"HUDObjectBelt"',s)
  self.assertIn('"ActivateBelt"',s)
 def test_contact_ownership_and_cancel(self):
  s=(ROOT/'DXWidgets/src/window/sdl3/sdl3_display_window.cpp').read_text()
  self.assertIn('DirectTouchActive && e.fingerID==DirectTouchFinger',s)
  self.assertIn('if(Touch.menu)return;',s)
  self.assertIn('window->CancelDirectTouch();window->Touch.Reset()',s)
  self.assertIn('entry.second->CancelDirectTouch()',s)
 def test_no_relative_menu_overlay(self):
  s=(ROOT/'DXWidgets/src/window/sdl3/sdl3_display_backend.cpp').read_text()
  self.assertIn('!window->TouchEnabled || (window->Touch.menu && !IOSTouch::IsEditing())',s)
 def test_dialogue_metrics_match_paint(self):
  s=(ROOT/'DXEngine/Packages/Extension/Windows/UGC.cpp').read_text()
  self.assertIn('IsA("ConWindowActive")',s)
  self.assertIn('font->GetPageGlyph(ch).USize * MobileFontScale',s)
  self.assertIn('glyph.USize*MobileFontScale',s)
  self.assertIn('MobileFontScale = settings.mobileFontScale',s)
if __name__=='__main__':unittest.main()
