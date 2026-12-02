"""
Analise da base 'Mental Health & Social Media Balance' e geracao dos
artefatos que alimentam o Prolog.

Saidas:
  limiares.pl       -> fatos limiar/2 derivados dos quantis da base
  registros.pl      -> fatos registro/5 (usados em validar.pl)
  estatisticas.json -> distribuicoes e correlacoes (comparacao de perfil na API)
"""
import json
import sys
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).parent
CSV = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dados" / "base.csv"

df = pd.read_csv(CSV)
df.columns = ["id", "idade", "genero", "tela", "sono", "estresse",
              "detox", "exercicio", "plataforma", "felicidade"]
assert df.isna().sum().sum() == 0, "base com valores faltantes"

# ---------- limiares derivados dos dados ----------
q = lambda s, p: float(s.quantile(p))


def cauda_inferior(s, p):
    """Maior valor v tal que a fracao de registros com s <= v nao passa de p."""
    return float(max(v for v in sorted(s.unique()) if (s <= v).mean() <= p))


limiares = {
    "tela_alta": q(df.tela, 0.75),                      # quartil superior
    "estresse_alto": q(df.estresse, 0.75),              # quartil superior
    "sono_ruim_max": cauda_inferior(df.sono, 0.125),     # ate 12,5% piores
    "felicidade_baixa_max": cauda_inferior(df.felicidade, 0.125),
}
# faixa favoravel: definida manualmente (nao e quantil)
manuais = {"favoravel_tela_max": 5.0, "favoravel_sono_min": 7, "favoravel_estresse_max": 6}

with open(ROOT / "limiares.pl", "w", encoding="utf-8") as f:
    f.write("% GERADO por analise_base.py -- nao editar a mao.\n")
    f.write("% Limiares derivados dos quantis da base.\n")
    for k, v in limiares.items():
        f.write(f"limiar({k}, {v:g}).\n")
    f.write("% Faixa favoravel: definida manualmente.\n")
    for k, v in manuais.items():
        f.write(f"limiar({k}, {v:g}).\n")

with open(ROOT / "registros.pl", "w", encoding="utf-8") as f:
    f.write("% GERADO por analise_base.py: registro(Id, Tela, Sono, Estresse, Felicidade).\n")
    for r in df.itertuples():
        f.write(f"registro('{r.id}', {r.tela:g}, {r.sono:g}, {r.estresse:g}, {r.felicidade:g}).\n")

cols = ["tela", "sono", "estresse", "felicidade"]
stats = {
    "n": int(len(df)),
    "limiares": limiares,
    "distribuicao": {c: sorted(df[c].tolist()) for c in cols},
    "correlacoes": df[cols + ["idade", "detox", "exercicio"]].corr().round(3).to_dict(),
}
(ROOT / "estatisticas.json").write_text(json.dumps(stats, ensure_ascii=False), encoding="utf-8")

# ---------- relatorio exploratorio ----------
print(f"{len(df)} registros | limiares: {limiares}")
print("\nCorrelacoes (variaveis centrais):")
print(df[cols].corr().round(2))
print("\nVariaveis sem sinal (correlacao com felicidade):")
print(df[["idade", "detox", "exercicio"]].corrwith(df.felicidade).round(2))
print("\nPor faixa de tela:")
print(df.groupby(pd.cut(df.tela, [0, 3, 5, 7, 12]), observed=True)[["sono", "estresse", "felicidade"]]
      .agg(["mean"]).round(2))
