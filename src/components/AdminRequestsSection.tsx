import { useEffect, useState } from "react";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { toast } from "sonner";
import { ShieldCheck } from "lucide-react";

interface AdminRequest {
  id: string;
  full_name: string;
  email: string;
  created_at: string;
}

const AdminRequestsSection = () => {
  const [requests, setRequests] = useState<AdminRequest[]>([]);
  const [busyId, setBusyId] = useState<string | null>(null);

  const load = async () => {
    const { data, error } = await supabase
      .from("admin_requests")
      .select("id, full_name, email, created_at")
      .eq("status", "pending")
      .order("created_at", { ascending: false });
    if (!error) setRequests(data || []);
  };

  useEffect(() => { load(); }, []);

  const review = async (id: string, approve: boolean) => {
    setBusyId(id);
    const { error } = await supabase.rpc("review_admin_request", { _request_id: id, _approve: approve });
    setBusyId(null);
    if (error) { toast.error("Could not update this request."); return; }
    toast.success(approve ? "Teacher approved as administrator" : "Request rejected");
    load();
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2"><ShieldCheck className="h-5 w-5" />Administrator Requests</CardTitle>
        <CardDescription>Teachers who asked for administrator access at sign-up</CardDescription>
      </CardHeader>
      <CardContent>
        {requests.length === 0 ? (
          <p className="text-sm text-muted-foreground">No pending requests.</p>
        ) : (
          <div className="space-y-2">
            {requests.map((r) => (
              <div key={r.id} className="flex items-center justify-between gap-2 rounded-lg border p-3">
                <div className="min-w-0">
                  <p className="font-medium truncate">{r.full_name}</p>
                  <p className="text-xs text-muted-foreground truncate">{r.email} • {new Date(r.created_at).toLocaleDateString()}</p>
                </div>
                <div className="flex gap-2">
                  <Button size="sm" disabled={busyId === r.id} onClick={() => review(r.id, true)}>Approve</Button>
                  <Button size="sm" variant="outline" disabled={busyId === r.id} onClick={() => review(r.id, false)}>Reject</Button>
                </div>
              </div>
            ))}
          </div>
        )}
      </CardContent>
    </Card>
  );
};

export default AdminRequestsSection;
