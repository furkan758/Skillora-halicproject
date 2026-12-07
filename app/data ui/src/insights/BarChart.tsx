import { useId } from 'react';
export default function BarChart({ title, rows, percent=false }: {
  title: string; rows: { key: string | number; label: string; value: number; secondary?: number }[]; percent?: boolean;
}) {
  const id=useId();
  const maximum=percent?100:Math.max(1,...rows.map(r=>r.value));
  if(!rows.length) return <p className="insights-empty">No records to chart yet.</p>;
  return <>
    <svg className="insights-chart" viewBox={`0 0 650 ${rows.length*42+12}`} role="img" aria-labelledby={id}>
      <title id={id}>{title}</title>
      {rows.map((row,i)=><g key={row.key} transform={`translate(0,${i*42+6})`}>
        <title>{row.label}: {row.value}{percent?'%':''}{row.secondary!==undefined?`; available: ${row.secondary}`:''}</title>
        <text x="0" y="17" className="chart-label">{row.label.length>24?row.label.slice(0,23)+'…':row.label}</text>
        <rect x="200" y="1" width="370" height="22" rx="4" className="chart-track" />
        <rect x="200" y="1" width={370*row.value/maximum} height="22" rx="4" className="chart-main" />
        {row.secondary!==undefined&&<rect x="200" y="1" width={370*row.secondary/maximum} height="22" rx="4" className="chart-secondary" />}
        <text x="586" y="17" className="chart-value">{row.value}{percent?'%':''}</text>
      </g>)}
    </svg>
    <details className="chart-data"><summary>View chart data</summary><table><thead><tr><th>Item</th><th>Value</th>{rows.some(r=>r.secondary!==undefined)&&<th>Available</th>}</tr></thead>
      <tbody>{rows.map(r=><tr key={r.key}><td>{r.label}</td><td>{r.value}{percent?'%':''}</td>{r.secondary!==undefined&&<td>{r.secondary}</td>}</tr>)}</tbody></table></details>
  </>;
}
