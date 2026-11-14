from pathlib import Path
import unittest,shutil,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
class PersonaNavigation(unittest.TestCase):
 def test_mailbox_behavior(self):
  compiler=shutil.which('clang++') or shutil.which('g++')
  if not compiler:self.skipTest('Host C++ unavailable; compiled in Mac CI')
  with tempfile.TemporaryDirectory() as tmp:
   exe=Path(tmp)/'persona-nav'
   subprocess.run([compiler,'-std=c++17',str(ROOT/'tests/ios/persona_nav.cpp'),'-o',str(exe)],check=True)
   subprocess.run([str(exe)],check=True)
 def test_native_targets_and_badge_clearance(self):
  s=(ROOT/'ports/ios/MainIOS.mm').read_text()
  for text in ('IOSPersonaNav::Read()', 'IOSPersonaNav::Request(self.generation,self.itemIndex)', 'snapshot.items.empty() || IOSTouch::IsEditing()', 'constraintEqualToConstant:44', 'systemFontOfSize:16', 'safeAreaLayoutGuide.topAnchor constant:108'):
   self.assertIn(text,s)
  self.assertNotIn('ActivateButton(',s) # engine objects never touched on UIKit thread
