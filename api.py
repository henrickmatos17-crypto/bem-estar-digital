"""
API do assistente de bem-estar digital.

Recebe o perfil do usuario, consulta a base de conhecimento em Prolog
(regras.pl, via subprocesso do SWI-Prolog) e devolve o resultado em JSON.

Rodar:  uvicorn api:app --reload --port 8000
Docs:   http://localhost:8000/docs
"""
import bisect
import json
import subprocess
from pathlib import Path
from typing import Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, model_validator

ROOT = Path(__file__).parent
STATS_FILE = ROOT / "estatisticas.json"
SWIPL_TIMEOUT_S = 10

AVISO = ("Ferramenta de apoio à reflexão, não de diagnóstico. Os indicadores são "
         "associações observadas em uma base de dados de origem não documentada "
         "(possivelmente sintética) e não indicam causalidade.")

if not STATS_FILE.exists():
    raise SystemExit("estatisticas.json não encontrado. Rode antes: python analise_base.py")
STATS = json.loads(STATS_FILE.read_text(encoding="utf-8"))

app = FastAPI(title="Bem-estar digital (Prolog)", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],  # Vite
    allow_methods=["*"],
    allow_headers=["*"],
)


class Perfil(BaseModel):
    tela: float = Field(..., ge=0, le=24, description="Horas de tela por dia")
    sono: Optional[int] = Field(None, ge=1, le=10, description="Qualidade do sono (1 a 10), informada diretamente")
    sono_respostas: Optional[list[int]] = Field(
        None, description="Respostas do questionario de sono: [latencia, despertares, descanso, sonolencia], cada uma de 0 (melhor) a 3 (pior)")
    horas_sono: Optional[float] = Field(None, ge=0, le=24, description="Horas de sono por noite, opcional (regra da literatura)")
    estresse: int = Field(..., ge=1, le=10, description="Nível de estresse (1 a 10)")
    felicidade: Optional[int] = Field(None, ge=1, le=10, description="Felicidade autorrelatada (1 a 10), opcional")

    @model_validator(mode="after")
    def exige_sono(self):
        if self.sono_respostas is not None:
            if len(self.sono_respostas) != 4 or any(not 0 <= r <= 3 for r in self.sono_respostas):
                raise ValueError("sono_respostas deve ter 4 valores entre 0 e 3")
        if self.sono is None and self.sono_respostas is None:
            raise ValueError("Informe 'sono' (1 a 10) ou 'sono_respostas' (questionario).")
        return self


def percentil(chave: str, valor: float) -> float:
    """Posição do valor na base (0-100), contando metade dos empates."""
    dist = STATS["distribuicao"][chave]
    abaixo = bisect.bisect_left(dist, valor)
    ate = bisect.bisect_right(dist, valor)
    return round(100 * (abaixo + (ate - abaixo) / 2) / len(dist), 1)


def consultar_prolog(perfil: Perfil) -> dict:
    # Somente numeros validados pelo pydantic entram no objetivo Prolog.
    itens = [f"tela={round(perfil.tela, 2)}", f"estresse={perfil.estresse}"]
    if perfil.sono_respostas is not None:
        itens.append(f"sono_respostas=[{','.join(str(int(r)) for r in perfil.sono_respostas)}]")
    else:
        itens.append(f"sono={perfil.sono}")
    if perfil.horas_sono is not None:
        itens.append(f"horas_sono={round(perfil.horas_sono, 2)}")
    if perfil.felicidade is not None:
        itens.append(f"felicidade={perfil.felicidade}")
    objetivo = f"json_analise([{','.join(itens)}]),halt"
    try:
        proc = subprocess.run(
            ["swipl", "-q", "-g", objetivo, str(ROOT / "regras.pl")],
            capture_output=True, text=True, encoding="utf-8",
            timeout=SWIPL_TIMEOUT_S, cwd=ROOT,
        )
    except FileNotFoundError:
        raise HTTPException(500, "swipl não encontrado. Instale: sudo apt install swi-prolog")
    except subprocess.TimeoutExpired:
        raise HTTPException(504, "O Prolog demorou demais para responder.")
    if proc.returncode != 0 or not proc.stdout.strip():
        raise HTTPException(500, f"Erro no Prolog: {proc.stderr.strip()[:300]}")
    return json.loads(proc.stdout)


@app.get("/saude")
def saude():
    return {"status": "ok", "registros_na_base": STATS["n"]}


@app.get("/limiares")
def limiares():
    """Limiares usados pelas regras (transparência para a interface)."""
    return {"limiares": STATS["limiares"], "aviso": AVISO}


@app.post("/analisar")
def analisar(perfil: Perfil):
    resultado = consultar_prolog(perfil)
    dados_perfil = perfil.model_dump()
    sono_estimado = resultado.get("sono_estimado")
    if sono_estimado is not None:
        dados_perfil["sono"] = sono_estimado
    comparacao = {"tela": percentil("tela", perfil.tela),
                  "sono": percentil("sono", dados_perfil["sono"]),
                  "estresse": percentil("estresse", perfil.estresse)}
    if perfil.felicidade is not None:
        comparacao["felicidade"] = percentil("felicidade", perfil.felicidade)
    return {
        "perfil": dados_perfil,
        "sono_estimado": sono_estimado,
        "nivel": resultado["nivel"],
        "rotulo": resultado["rotulo"],
        "indicadores": resultado["indicadores"],
        "percentis": comparacao,
        "aviso": AVISO,
    }