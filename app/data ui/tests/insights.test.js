import test from 'node:test';
import assert from 'node:assert/strict';
import { api } from '../src/api.ts';
import { makeStore } from '../src/reduxToolKit/store.ts';
import { fetchInsights } from '../src/reduxToolKit/insightsSlice.ts';
const data=(time)=>({generatedAt:time,departments:[],skills:[],demand:[],candidates:[],scenarios:[]});
test('live insights use the API and keep the newest request',async()=>{
  const store=makeStore();let finish;
  const old=api.defaults.adapter;
  api.defaults.adapter=async config=>({data:await new Promise(resolve=>{finish=resolve;}),status:200,statusText:'OK',headers:{},config});
  try {
    const first=store.dispatch(fetchInsights());
    api.defaults.adapter=async config=>({data:data('new'),status:200,statusText:'OK',headers:{},config});
    await store.dispatch(fetchInsights());finish(data('old'));await first;
    assert.equal(store.getState().insights.data.generatedAt,'new');
  } finally {api.defaults.adapter=old;}
});
