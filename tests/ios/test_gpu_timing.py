from pathlib import Path
import unittest
ROOT=Path(__file__).resolve().parents[2]
class NoMobileDiagnostic(unittest.TestCase):
 def test_requested_removal(self):
  for name in ('DXEngine/Render/RenderSubsystem.cpp','DXEngine/RenderDevice/Vulkan/CommandBufferManager.cpp'):
   s=(ROOT/name).read_text()
   for probe in ('ProbeFenceMs','ProbeFrames','sampleFrames','phaseLock','renderedFPS'):
    self.assertNotIn(probe,s)
  ui=(ROOT/'ports/ios/MainIOS.mm').read_text()
  self.assertNotIn('Render %@ FPS',ui)
  self.assertIn('DXEUpdateMobileUI',ui)
