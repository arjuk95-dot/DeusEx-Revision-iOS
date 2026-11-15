from pathlib import Path
import unittest,subprocess,shutil,tempfile
ROOT=Path(__file__).resolve().parents[2]
class HUDHold(unittest.TestCase):
 def test_hold_behavior(self):
  compiler=shutil.which('clang++') or shutil.which('g++')
  if not compiler:self.skipTest('C++ host test runs on Mac CI')
  with tempfile.TemporaryDirectory() as d:
   exe=Path(d)/'hud-hold'
   subprocess.run([compiler,'-std=c++17',str(ROOT/'tests/ios/hud_hold.cpp'),'-o',str(exe)],check=True)
   subprocess.run([str(exe)],check=True)
 def test_actual_state_and_actions(self):
  s=(ROOT/'DXEngine/Packages/Extension/Windows/TabGroup/URootWindow.cpp').read_text()
  for t in ('GetProperty("Item")','MobileHeldItem==player->Weapon()','"ReloadWeapon"','"ShowGoalsWindow"','"ShowMainMenu"','player->bToggleCrouch()','DXEMobileHaptic()','MobileHUDKeyring','"NanoKeyRing"','GetProperty("objectNum")','"ActivateBelt"','ExpressionValue::IntValue(MobileBeltSlot)'):
   self.assertIn(t,s)
  self.assertIn('const bool tap=MobileHUDHold.Tap()',s)
  self.assertIn('MobileHUDHold.threshold>0',s)
  self.assertNotIn('MobileHUDSlots.size()==10',s)
  self.assertNotIn('MobileHUDSlots.back()',s)
  self.assertIn('*number<12',s)
  self.assertIn('button.id!=6 && button.id!=3 && button.id!=4',s)
