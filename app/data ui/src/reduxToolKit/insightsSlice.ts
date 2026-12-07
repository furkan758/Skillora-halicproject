import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../api';
import { apiError } from '../otherComponents/errors';
import type { ApiError, RequestStatus } from '../types';
import type { Insights } from '../insights/types';
export const fetchInsights = createAsyncThunk<Insights, void, { rejectValue: ApiError }>(
  'insights/fetch', async (_, { signal, rejectWithValue }) => {
    try { return (await api.get<Insights>('/analytics', { signal })).data; }
    catch (error) { return rejectWithValue(apiError(error)); }
  });
const initialState: { data: Insights | null; status: RequestStatus; error: string | null; requestId: string | null } = {
  data: null, status: 'idle', error: null, requestId: null,
};
const slice = createSlice({ name: 'insights', initialState, reducers: {}, extraReducers: b => {
  b.addCase(fetchInsights.pending, (s,a) => { s.status='loading'; s.requestId=a.meta.requestId; s.error=null; })
   .addCase(fetchInsights.fulfilled,(s,a) => { if(s.requestId!==a.meta.requestId)return; s.data=a.payload; s.status='succeeded'; s.requestId=null; })
   .addCase(fetchInsights.rejected,(s,a) => { if(s.requestId!==a.meta.requestId)return; s.status='failed'; s.error=a.payload?.message||'Could not load live insights.'; s.requestId=null; });
}});
export default slice.reducer;
