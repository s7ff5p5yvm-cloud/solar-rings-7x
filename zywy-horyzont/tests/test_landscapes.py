"""Verify generated MIP data, packaged keys and the visible grades."""
from pathlib import Path
import json
import re
import unittest
from PIL import Image, ImageChops

ROOT=Path(__file__).resolve().parents[1]
ASSETS=ROOT/'resources'/'landscapes'
BUILD=ROOT/'build-landscapes'/'resources'
RGB64={(r,g,b) for r in (0,85,170,255) for g in (0,85,170,255) for b in (0,85,170,255)}
def load_l(index): return Image.open(BUILD/f'Landscape_{index:03}.png').convert('RGB')
def luminance(image):
    px=image.get_flattened_data() if hasattr(image,"get_flattened_data") else image.getdata()
    return sum(sum(pixel)/3 for pixel in px)/(image.width*image.height)

class LandscapeCheck(unittest.TestCase):
    def test_artwork_contract(self):
        names=set(json.loads((ASSETS/'skyline.json').read_text()))
        self.assertEqual(names,{'city','krakow','town','town-fog','mountains','coast','fields','mazury','mazury-fog','tatry','forest'})
        for name in names:
            im=Image.open(ASSETS/f'{name}.png').convert('RGBA')
            self.assertEqual(im.size,(280,118))
            self.assertEqual(im.getchannel('A').getextrema(),(255,255))
    def test_palette_and_identifiers(self):
        refs=re.findall(r'<bitmap id="(\w+)"', (BUILD/'landscapes.xml').read_text())
        self.assertEqual(len(refs),9*4*5*5)
        self.assertEqual(len(set(refs)),len(refs))
        for ref in refs:
            image=Image.open(BUILD/(ref+'.png')).convert('RGB')
            self.assertEqual(image.size,(280,118))
            self.assertTrue(set(x[1] for x in image.getcolors(64))<=RGB64)
    def test_important_modes_are_distinct(self):
        # Scene 1 town + autumn, dim dusk/mist vs night vs bright clear.
        night=load_l(96); day=load_l(104); dusk=load_l(108); fog=load_l(110)
        self.assertIsNotNone(ImageChops.difference(dusk,fog).getbbox())
        self.assertLess(luminance(night),luminance(day)*0.82)
        self.assertIsNotNone(ImageChops.difference(load_l(24),load_l(40)).getbbox())
    def test_lakes_keep_distinct_weather_and_daylight(self):
        for scene in (5,):
            day=load_l(scene*64+24)
            rain=load_l(scene*64+25)
            fog=load_l(scene*64+26)
            night=load_l(scene*64+16)
            for x in (rain,fog,night):
                self.assertIsNotNone(ImageChops.difference(day,x).getbbox())
            self.assertLess(luminance(night),luminance(day)*0.82)
    def test_every_storm_is_darker_than_its_matching_rain_scene(self):
        for scene in range(9):
            for season in range(4):
                rain=load_l(scene*64+season*16+9)
                storm=load_l(576+scene*16+season*4+2)
                self.assertIsNotNone(ImageChops.difference(rain,storm).getbbox())
                self.assertLess(luminance(storm),luminance(rain),f"{scene=} {season=}")
    def test_civil_dusk_darkens_all_weather_and_night_is_darker(self):
        for scene in range(9):
            for season in range(4):
                for atm in range(5):
                    base=scene*64+season*16
                    storm=576+scene*16+season*4
                    day=load_l(storm+2 if atm==4 else base+8+atm)
                    night=load_l(storm if atm==4 else base+atm)
                    dusk=load_l(720+scene*20+season*5+atm)
                    self.assertLess(luminance(dusk),luminance(day)*0.90,(scene,season,atm))
                    self.assertLess(luminance(night),luminance(dusk)*0.89,(scene,season,atm))
        # Kraków, December, fog, top strip visible within the round bezel.
        night=load_l(8*64+3*16+2).crop((89,14,191,37))
        dusk=load_l(720+8*20+3*5+2).crop((89,14,191,37))
        self.assertLess(luminance(night),41)
        self.assertLess(luminance(night),luminance(dusk))
        reds,greens,blues=[luminance(Image.merge('RGB',(c,c,c))) for c in night.split()]
        self.assertGreater(blues,2*max(reds,greens))

    def test_artwork_is_not_reused_for_other_scenes(self):
        for s in range(8):
            self.assertIsNotNone(ImageChops.difference(load_l(s*64+24),load_l((s+1)*64+24)).getbbox())

if __name__=='__main__': unittest.main()
