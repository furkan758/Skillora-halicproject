import { useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import { useAppDispatch, useAppSelector } from '../reduxToolKit/hooks';
import { fetchInsights } from '../reduxToolKit/insightsSlice';
import RequestFeedback from '../otherComponents/RequestFeedback';
import BarChart from './BarChart';
import DocumentRegister from './DocumentRegister';
import '../scss/insights.scss';
export default function InsightsPage() {
  const dispatch=useAppDispatch(),{data,status,error}=useAppSelector(s=>s.insights);
  const revision=useAppSelector(s=>s.catalog.revision);
  const [skillId,setSkillId]=useState('');
  useEffect(()=>{
    const task=dispatch(fetchInsights());
    const interval=window.setInterval(()=>{if(document.visibilityState==='visible')dispatch(fetchInsights());},30000);
    const focus=()=>{dispatch(fetchInsights());}; window.addEventListener('focus',focus);
    return ()=>{task.abort();clearInterval(interval);window.removeEventListener('focus',focus);};
  },[dispatch,revision]);
  const options=data?Array.from(new Map(data.candidates.map(r=>[r.SkillID,r.SkillName])).entries()):[];
  const activeSkill=options.some(([id])=>String(id)===skillId)?Number(skillId):options[0]?.[0];
  return <>
    <section className="page-heading insights-heading"><div><div className="eyebrow">FROM SKILLS TO DECISIONS</div><h1>Workspace insights<span>.</span></h1><p>Explore your team, project demand and saved proposal scores.</p></div>
      <button className="button secondary" disabled={status==='loading'} onClick={()=>dispatch(fetchInsights())}><RefreshCw size={15}/>Refresh insights</button></section>
    <RequestFeedback status={status} error={error} onRetry={()=>dispatch(fetchInsights())}/>
    {data&&<>
      <p className="insights-updated" role="status">Updated {new Date(data.generatedAt).toLocaleString('en-GB')} · Refreshes every 30 seconds while visible</p>
      <div className="insights-grid">
        <section className="insight-card"><h2>People & availability</h2><p>Active employees by department. Availability is a current status, not booked hours.</p><div className="chart-legend"><span>Total people</span><span>Available</span></div>
          <BarChart title="Employees and available employees by department" rows={data.departments.map(r=>({key:r.DepartmentID,label:r.DepartmentName,value:r.EmployeeCount,secondary:r.AvailableCount}))}/></section>
        <section className="insight-card"><h2>Skill coverage</h2><p>Top 12 active skills by assigned people. Unassessed people are included in coverage.</p>
          <BarChart title="Assigned people per skill" rows={data.skills.map(r=>({key:r.SkillID,label:r.SkillName,value:r.TeamMemberCount}))}/>
          <details className="chart-data"><summary>View assessed proficiency</summary><table><thead><tr><th>Skill</th><th>Assessed</th><th>Average / 5</th></tr></thead><tbody>{data.skills.map(r=><tr key={r.SkillID}><td>{r.SkillName}</td><td>{r.AssessedCount}</td><td>{r.AvgProficiency?.toFixed(2)??'Unassessed'}</td></tr>)}</tbody></table></details></section>
        <section className="insight-card"><h2>Most requested skills</h2><p>Places requested across saved and archived proposals. Alternatives can reuse people.</p>
          <BarChart title="Requested places by skill" rows={data.demand.map(r=>({key:r.SkillID,label:r.SkillName,value:r.RequestedPlaces}))}/></section>
        <section className="insight-card"><h2>Saved team comparison</h2><p>Top 10 proposals by their saved, person-weighted score. This is not a success prediction.</p>
          <BarChart title="Saved scenario compatibility percentages" percent rows={data.scenarios.map(r=>({key:r.ScenarioID,label:r.ProjectTitle,value:r.AverageCompatibility}))}/></section>
      </div>
      <section className="insight-card candidate-insights"><div className="insight-title"><div><h2>Available talent shortlist</h2><p>Top five assessed people for one skill. Names are masked in this overview.</p></div><label>Skill<select value={activeSkill??''} onChange={e=>setSkillId(e.target.value)}>{options.map(([id,name])=><option key={id} value={id}>{name}</option>)}</select></label></div>
        <div className="insights-table-wrap"><table><thead><tr><th>Rank</th><th>Employee</th><th>Skill</th><th>Compatibility</th></tr></thead><tbody>{data.candidates.filter(r=>r.SkillID===activeSkill).map(r=><tr key={r.EmployeeID}><td>{r.CandidateRank}</td><td>{r.DisplayName}<small>Employee #{r.EmployeeID}</small></td><td>{r.SkillName}</td><td>{r.Compatibility}%</td></tr>)}</tbody></table></div>
        {!options.length&&<p className="insights-empty">No available assessed employees yet.</p>}</section>
    </>}
    <DocumentRegister/>
  </>;
}
