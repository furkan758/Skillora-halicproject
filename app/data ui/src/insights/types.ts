export interface Insights {
  generatedAt: string;
  departments: { DepartmentID: number; DepartmentName: string; EmployeeCount: number; AvailableCount: number }[];
  skills: { SkillID: number; SkillName: string; FolderName: string; TeamMemberCount: number; AssessedCount: number; AvgProficiency: number | null }[];
  demand: { SkillID: number; SkillName: string; RequestedPlaces: number; ScenarioCount: number }[];
  candidates: { SkillID: number; SkillName: string; EmployeeID: number; DisplayName: string; Compatibility: number; CandidateRank: number }[];
  scenarios: { ScenarioID: number; ProjectTitle: string; SelectedPeople: number; AverageCompatibility: number; ScoreRank: number }[];
}
export interface ScenarioDocument {
  number: number; displayNumber: string; scenarioId: number | null; scenarioVersion: number;
  projectTitle: string; issuedAt: string; status: 'ISSUED' | 'VOID'; voidReason: string | null; voidedAt: string | null;
}
