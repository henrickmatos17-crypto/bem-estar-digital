import { useState } from 'react'

const API = import.meta.env.VITE_API_URL ?? 'http://localhost:8000'

// resp: respostas do questionario de sono (0 = melhor ... 3 = pior)
const EXEMPLOS = [
  { nome: 'Uso noturno intenso', v: { tela: 8.5, resp: [3, 2, 3, 2], horas: 4.5, estresse: 9, felicidade: 5 } },
  { nome: 'Tela alta, dorme bem', v: { tela: 7.5, resp: [1, 1, 1, 1], horas: 7.5, estresse: 5, felicidade: null } },
  { nome: 'Estresse sem tela', v: { tela: 4, resp: [1, 1, 2, 1], horas: 6.5, estresse: 9, felicidade: null } },
  { nome: 'Equilibrado', v: { tela: 3.5, resp: [1, 0, 1, 1], horas: 8, estresse: 4, felicidade: 9 } },
]

const PERGUNTAS = [
  { texto: 'Quanto tempo você costuma levar para pegar no sono?',
    opcoes: ['Até 15 minutos', '16 a 30 minutos', '31 a 60 minutos', 'Mais de 60 minutos'] },
  { texto: 'Quantas vezes você costuma acordar durante a noite?',
    opcoes: ['Nenhuma', 'Uma vez', '2 a 3 vezes', '4 vezes ou mais'] },
  { texto: 'Como você se sente ao acordar?',
    opcoes: ['Descansado', 'Um pouco cansado', 'Cansado', 'Muito cansado'] },
  { texto: 'Com que frequência sente muito sono durante o dia?',
    opcoes: ['Quase nunca', 'Às vezes', 'Com frequência', 'Quase todos os dias'] },
]

const SINAIS = [
  ['Tela', 'uso_intenso_tela'],
  ['Sono', 'sono_comprometido'],
  ['Estresse', 'estresse_elevado'],
]

const PERCENTIS = [
  ['tela', 'Tela diária', (v) => `${fmt(v)} h`],
  ['sono', 'Qualidade do sono (estimada)', (v) => `${v}/10`],
  ['estresse', 'Estresse', (v) => `${v}/10`],
  ['felicidade', 'Felicidade', (v) => `${v}/10`],
]

const FORM_INICIAL = { tela: 5, estresse: 6, felicidade: 7, horas: 7 }

const fmt = (n) => Number(n).toLocaleString('pt-BR', { maximumFractionDigits: 1 })

function Campo({ id, rotulo, valor, min, max, step, exibir, dica, onChange }) {
  return (
    <div className="campo">
      <div className="campo-topo">
        <label htmlFor={id}>{rotulo}</label>
        <output htmlFor={id}>{exibir}</output>
      </div>
      <input id={id} type="range" min={min} max={max} step={step} value={valor}
             onChange={(e) => onChange(Number(e.target.value))} />
      {dica && <p className="dica">{dica}</p>}
    </div>
  )
}

function Sono({ resp, onResp, usaHoras, onUsaHoras, horas, onHoras }) {
  return (
    <fieldset className="sono">
      <legend>Seu sono</legend>

      <label className="opcional">
        <input type="checkbox" checked={usaHoras} onChange={(e) => onUsaHoras(e.target.checked)} />
        Informar quantas horas durmo por noite
      </label>
      {usaHoras && (
        <Campo id="horas" rotulo="Horas de sono por noite" valor={horas} min={3} max={12} step={0.5}
               exibir={`${fmt(horas)} h`} onChange={onHoras} />
      )}

      {PERGUNTAS.map((q, i) => (
        <fieldset key={q.texto} className="pergunta">
          <legend>{q.texto}</legend>
          <div className="opcoes">
            {q.opcoes.map((o, j) => (
              <label key={o} className={resp[i] === j ? 'marcada' : ''}>
                <input type="radio" name={`q${i}`} checked={resp[i] === j}
                       onChange={() => onResp(i, j)} />
                {o}
              </label>
            ))}
          </div>
        </fieldset>
      ))}
    </fieldset>
  )
}

function Indicador({ ind }) {
  const literatura = ind.fonte === 'literatura'
  return (
    <article className="indicador">
      <span className={`selo ${literatura ? 'selo-lit' : ''}`}>
        {literatura ? 'Baseado na literatura · fora do nível de atenção' : 'Baseado nos dados da base'}
      </span>
      <h3>{ind.titulo}</h3>
      <p>{ind.recomendacao}</p>
      <details>
        <summary>Por que isso apareceu?</summary>
        <ul>{ind.evidencias.map((e) => <li key={e}>{e}</li>)}</ul>
        {ind.referencia && <p className="dica">Referência: {ind.referencia}</p>}
      </details>
    </article>
  )
}

export function Resultado({ r }) {
  const ativos = new Set(r.indicadores.map((i) => i.id))
  const principais = r.indicadores.filter((i) => i.principal)
  const detalhes = r.indicadores.filter((i) => !i.principal)

  return (
    <div className="resultado" aria-live="polite">
      <section className={`nivel nivel-${r.rotulo}`}>
        <p className="nivel-texto">Nível de atenção nos hábitos</p>
        <h2>{r.rotulo}</h2>
        <p>{r.nivel} de 3 sinais de risco ativos</p>
        <p className="nivel-nota">Considera apenas tela, sono e estresse. Humor e horas de sono aparecem à parte, abaixo.</p>
        <ul className="sinais" aria-label="Sinais de risco">
          {SINAIS.map(([nome, id]) => (
            <li key={id} className={ativos.has(id) ? 'aceso' : ''}>
              {nome}<span className="sr"> {ativos.has(id) ? 'ativo' : 'sem alerta'}</span>
            </li>
          ))}
        </ul>
      </section>

      <section>
        <h2 className="secao">O que o sistema encontrou</h2>
        {principais.length === 0 && <p>Nenhum indicador foi ativado para este perfil.</p>}
        {principais.map((i) => <Indicador key={i.id} ind={i} />)}
        {detalhes.length > 0 && (
          <details className="outras">
            <summary>Outras regras ativadas ({detalhes.length})</summary>
            {detalhes.map((i) => (
              <div key={i.id} className="outra">
                <strong>{i.titulo}</strong>
                <ul>{i.evidencias.map((e) => <li key={e}>{e}</li>)}</ul>
              </div>
            ))}
          </details>
        )}
      </section>

      <section>
        <h2 className="secao">Comparação com a base</h2>
        <p className="dica">A marca mostra onde seu valor fica entre os respondentes da base: quanto mais à direita, maior o valor.</p>
        {PERCENTIS.filter(([k]) => r.percentis[k] !== undefined).map(([k, nome, f]) => (
          <div key={k} className="barra-linha">
            <div className="barra-topo">
              <span>{nome}: {f(r.perfil[k])}</span>
              <span>maior que {fmt(r.percentis[k])}% da base</span>
            </div>
            <div className="barra" role="img" aria-label={`${nome}: percentil ${r.percentis[k]}`}>
              <i style={{ left: `${r.percentis[k]}%` }} />
            </div>
          </div>
        ))}
      </section>

      <p className="aviso">{r.aviso}</p>
    </div>
  )
}

export default function App() {
  const [f, setF] = useState(FORM_INICIAL)
  const [resp, setResp] = useState([null, null, null, null])
  const [usaHoras, setUsaHoras] = useState(true)
  const [usaFelicidade, setUsaFelicidade] = useState(true)
  const [res, setRes] = useState(null)
  const [erro, setErro] = useState(null)
  const [carregando, setCarregando] = useState(false)

  const set = (k) => (v) => setF((o) => ({ ...o, [k]: v }))
  const respondeu = resp.every((x) => x !== null)

  const aplicarExemplo = ({ v }) => {
    setF({ tela: v.tela, estresse: v.estresse, felicidade: v.felicidade ?? 7, horas: v.horas })
    setResp(v.resp)
    setUsaHoras(true)
    setUsaFelicidade(v.felicidade !== null)
    setRes(null); setErro(null)
  }

  function reiniciar() {
    setF(FORM_INICIAL)
    setResp([null, null, null, null])
    setUsaHoras(true)
    setUsaFelicidade(true)
    setRes(null)
    setErro(null)
    window.scrollTo({ top: 0 })
  }

  async function analisar(e) {
    e.preventDefault()
    setCarregando(true); setErro(null)
    const corpo = { tela: f.tela, estresse: f.estresse, sono_respostas: resp,
                    horas_sono: usaHoras ? f.horas : null,
                    felicidade: usaFelicidade ? f.felicidade : null }
    try {
      const resp = await fetch(`${API}/analisar`, {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(corpo),
      })
      if (!resp.ok) throw new Error(`A API respondeu com erro ${resp.status}.`)
      setRes(await resp.json())
    } catch (err) {
      setRes(null)
      setErro(err instanceof TypeError
        ? `Não consegui falar com a API em ${API}. Confira se o servidor está rodando (uvicorn api:app --port 8000).`
        : err.message)
    } finally {
      setCarregando(false)
    }
  }

  return (
    <main className="pagina">
      <header className="topo">
        <h1>Bem-estar digital</h1>
        <p>Informe como é sua rotina. Regras lógicas em Prolog mostram quais hábitos
           merecem atenção e explicam cada conclusão.</p>
      </header>

      <div className="colunas">
        <form className="form" onSubmit={analisar}>
          <div className="exemplos">
            <span>Perfis de exemplo</span>
            {EXEMPLOS.map((x) => (
              <button type="button" key={x.nome} className="chip" onClick={() => aplicarExemplo(x)}>
                {x.nome}
              </button>
            ))}
          </div>

          <Campo id="tela" rotulo="Tempo de tela por dia" valor={f.tela} min={0} max={16} step={0.1}
                 exibir={`${fmt(f.tela)} h`} dica="Total do dia, sem contar estudo e trabalho obrigatório." onChange={set('tela')} />
          <Sono resp={resp} onResp={(i, j) => setResp((o) => o.map((x, k) => (k === i ? j : x)))}
                usaHoras={usaHoras} onUsaHoras={setUsaHoras} horas={f.horas} onHoras={set('horas')} />
          <Campo id="estresse" rotulo="Nível de estresse" valor={f.estresse} min={1} max={10} step={1}
                 exibir={`${f.estresse}/10`} dica="1 é muito tranquilo, 10 é muito estressado." onChange={set('estresse')} />

          <label className="opcional">
            <input type="checkbox" checked={usaFelicidade} onChange={(e) => setUsaFelicidade(e.target.checked)} />
            Informar também como me sinto em geral
          </label>
          {usaFelicidade && (
            <Campo id="felicidade" rotulo="Felicidade" valor={f.felicidade} min={1} max={10} step={1}
                   exibir={`${f.felicidade}/10`} onChange={set('felicidade')} />
          )}

          <button className="enviar" type="submit" disabled={carregando || !respondeu}>
            {carregando ? 'Analisando…' : 'Analisar meu perfil'}
          </button>
          {!respondeu && <p className="dica">Responda as 4 perguntas sobre o sono para analisar.</p>}
          <button type="button" className="secundario" onClick={reiniciar}>Limpar e recomeçar</button>
        </form>

        <section className="saida">
          {erro && <p className="erro" role="alert">{erro}</p>}
          {res && <Resultado r={res} />}
          {res && (
            <button type="button" className="secundario nova" onClick={reiniciar}>Fazer nova análise</button>
          )}
          {!res && !erro && (
            <p className="vazio">Ajuste os controles e escolha “Analisar meu perfil”. O resultado aparece aqui, com as evidências de cada indicador.</p>
          )}
        </section>
      </div>
    </main>
  )
}