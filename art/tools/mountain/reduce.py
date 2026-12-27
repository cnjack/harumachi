"""Build a single weight-preserving surface from each original Rodin binding."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'rongwan'))
from reduce_cast import reduce

RAW = Path(__file__).resolve().parents[2]/'models/raw/rongwan_mountain'
BUDGET = {'elephant':27000,'macaque':22000,'muntjac':24000,'ayan':78000}
for key in sys.argv[sys.argv.index('--')+1:]:
    reduce(key, RAW, BUDGET[key])
