# Assistente de Bem-estar Digital em Prolog

Assistente que analisa hábitos digitais (tempo de tela, qualidade do sono e estresse) e indica sinais de atenção por meio de regras lógicas em Prolog, explicando cada conclusão com os fatos que a sustentam.

- **Prolog (SWI-Prolog):** base de conhecimento e regras (`regras.pl`)
- **Python (FastAPI):** API que consulta o Prolog (`api.py`)
- **React (Vite):** interface web (pasta `web/`)

> Ferramenta de apoio à reflexão, não de diagnóstico.

---

## Estrutura do projeto

```
bem_estar_digital/
├── regras.pl              # regras: estados, indicadores, nível de atenção
├── limiares.pl            # limiares (gerado a partir da base)
├── registros.pl           # 500 registros da base (usado na validação)
├── validar.pl             # validação das regras sobre os registros
├── perfis_teste.pl        # perfis de exemplo para testar no terminal
├── api.py                 # API FastAPI
├── analise_base.py        # gera limiares.pl, registros.pl e estatisticas.json
├── estatisticas.json      # distribuições para comparar o usuário com a base
├── requirements.txt       # dependências Python
├── dados/
│   └── base.csv           # base do Kaggle
└── web/                   # interface React (Vite)
```

Os arquivos `limiares.pl`, `registros.pl` e `estatisticas.json` **já estão prontos** no repositório. **Não é necessário rodar o `analise_base.py`** para executar o projeto.

---

## 1. Pré-requisitos

É preciso ter instalado: **Git**, **SWI-Prolog**, **Python 3.12** (ou superior) e **Node.js 22** (ou LTS recente).

### macOS (Homebrew)

Se não tiver o Homebrew, instale em https://brew.sh. Depois:

```bash
brew install swi-prolog python@3.12 node git
```

### Linux / WSL (Ubuntu)

```bash
sudo apt update
sudo apt install swi-prolog python3 python3-venv python3-pip nodejs npm git
```

### Windows (sem WSL)

Instale SWI-Prolog (https://www.swi-prolog.org, marcando a opção de adicionar ao **PATH**), Python (https://python.org), Node.js (https://nodejs.org) e Git.

### Conferir a instalação

```bash
swipl --version
python3 --version      # no Windows: python --version
node --version
git --version
```

Se algum comando der "command not found", **feche e abra o terminal novamente**.

---

## 2. Baixar o projeto

```bash
git clone https://github.com/SEU_USUARIO/bem-estar-digital.git
cd bem-estar-digital
```

---

## 3. Testar o Prolog sozinho

Dentro da pasta do projeto:

```bash
swipl -q -g rodar -t halt perfis_teste.pl
```

Deve imprimir seis perfis de teste, cada um com o nível de atenção, os indicadores e os motivos ("porque"). Se isso funcionar, o núcleo do sistema está correto.

Para rodar a validação sobre os 500 registros (opcional):

```bash
swipl -q -g relatorio -t halt validar.pl
```

---

## 4. Instalar as dependências Python e subir a API

```bash
python3 -m venv venv
source venv/bin/activate          # Windows (PowerShell): venv\Scripts\activate
pip install -r requirements.txt
uvicorn api:app --port 8000
```

Teste no navegador:

- http://localhost:8000/saude → deve mostrar `{"status":"ok","registros_na_base":500}`
- http://localhost:8000/docs → documentação interativa da API

**Deixe este terminal aberto.**

---

## 5. Instalar e subir a interface (em outro terminal)

Abra uma **nova aba/janela de terminal**:

```bash
cd bem-estar-digital/web
npm install
npm run dev
```

Abra no navegador: **http://localhost:5173**

---

## 6. Roteiro de demonstração

1. Carregue um perfil de exemplo de **risco alto** e veja o nível, os indicadores principais e o bloco **"Por que isso apareceu?"**.
2. Reduza o **estresse** e veja o nível de atenção cair.
3. Responda o **questionário de sono** no lugar da nota direta.
4. (Plano B) Mostre a saída Prolog pura no terminal:
   ```bash
   swipl -q -g rodar -t halt perfis_teste.pl
   ```

---

## Rodar no dia (resumo)

São sempre **dois terminais** abertos ao mesmo tempo:

| Terminal | Comandos |
|---|---|
| 1 (API) | `cd bem-estar-digital` → `source venv/bin/activate` → `uvicorn api:app --port 8000` |
| 2 (Interface) | `cd bem-estar-digital/web` → `npm run dev` |

Depois, abrir http://localhost:5173.

---