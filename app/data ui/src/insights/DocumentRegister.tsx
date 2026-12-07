import { useEffect, useState } from 'react';
import { Download, FileText, RefreshCw } from 'lucide-react';
import { api } from '../api';
import { apiError } from '../otherComponents/errors';
import ConfirmAction from '../otherComponents/ConfirmAction';
import Pagination from '../otherComponents/Pagination';
import { pageControls } from '../otherComponents/serverPage';
import type { PageResult } from '../types';
import type { ScenarioDocument } from './types';
const empty: PageResult<ScenarioDocument>={items:[],total:0,page:1,pageSize:15,totalPages:0};
export default function DocumentRegister() {
  const [records,setRecords]=useState(empty),[page,setPage]=useState(1),[revision,setRevision]=useState(0);
  const [error,setError]=useState(''),[busy,setBusy]=useState(false),[maskNames,setMaskNames]=useState(true);
  const [voiding,setVoiding]=useState<ScenarioDocument|null>(null),[reason,setReason]=useState('');
  useEffect(()=>{
    const controller=new AbortController(); setBusy(true); setError('');
    api.get<PageResult<ScenarioDocument>>('/documents',{params:{page},signal:controller.signal})
      .then(({data})=>setRecords(data)).catch(e=>{if(!controller.signal.aborted)setError(apiError(e).message);})
      .finally(()=>{if(!controller.signal.aborted)setBusy(false);});
    return ()=>controller.abort();
  },[page,revision]);
  async function download(record: ScenarioDocument) {
    try {
      const {data}=await api.get(`/documents/${record.number}`,{params:{maskNames}});
      const url=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));
      const link=document.createElement('a');link.href=url;link.download=`${record.displayNumber}${maskNames?'-masked':''}.json`;link.click();URL.revokeObjectURL(url);
    } catch(e){setError(apiError(e).message);}
  }
  return <section className="insight-card document-register">
    <div className="insight-title"><div><h2><FileText size={18}/> Issued scenario documents</h2><p>Numbers stay in the register, including voided documents.</p></div>
      <button className="button secondary" disabled={busy} onClick={()=>setRevision(v=>v+1)}><RefreshCw size={14}/>Refresh</button></div>
    <label className="privacy-toggle"><input type="checkbox" checked={maskNames} onChange={e=>setMaskNames(e.target.checked)}/>Mask names and omit client briefs in downloads</label>
    {error&&<p className="error" role="alert">{error}</p>}
    <div className="insights-table-wrap"><table><thead><tr><th>Document</th><th>Project</th><th>Issued</th><th>Status</th><th>Actions</th></tr></thead>
      <tbody>{records.items.map(r=><tr key={r.number}><td>{r.displayNumber}</td><td>{r.projectTitle}<small>Scenario version {r.scenarioVersion}</small></td><td>{new Date(r.issuedAt).toLocaleDateString('en-GB')}</td><td><span className={`document-status ${r.status.toLowerCase()}`}>{r.status}</span></td>
        <td><div className="document-buttons"><button className="button secondary" onClick={()=>download(r)}><Download size={13}/>Download</button>{r.status==='ISSUED'&&<button className="button secondary" onClick={()=>{setVoiding(r);setReason('');}}>Void</button>}</div></td></tr>)}</tbody></table></div>
    {!records.total&&!busy&&<p className="insights-empty">Open a saved scenario and choose “Issue document” to create the first numbered snapshot.</p>}
    <Pagination pagination={pageControls(records,setPage)} label="Documents"/>
    {voiding&&<ConfirmAction title={`Void ${voiding.displayNumber}?`} label="Void document" onClose={()=>setVoiding(null)} onConfirm={async()=>{
      await api.post(`/documents/${voiding.number}/void`,{reason:reason.trim()});setRevision(v=>v+1);
    }}><p>The number and original snapshot will be retained.</p><label className="document-reason">Reason<textarea value={reason} maxLength={500} onChange={e=>setReason(e.target.value)} required/></label></ConfirmAction>}
  </section>;
}
