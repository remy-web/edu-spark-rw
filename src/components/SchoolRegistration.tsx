import { useState } from "react";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger } from "@/components/ui/dialog";
import { Plus, School, Trash2, Loader2 } from "lucide-react";
import { toast } from "sonner";
import { schoolLevels, schoolRegistrationSchema } from "@/lib/school-registration";

type EnrollmentRow = { level: string; count: string };

export default function SchoolRegistration({ onRegistered }: { onRegistered: () => Promise<void> }) {
  const [open, setOpen] = useState(false);
  const [name, setName] = useState("");
  const [rows, setRows] = useState<EnrollmentRow[]>([{ level: "Secondary 1", count: "" }]);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");

  const updateRow = (index: number, field: keyof EnrollmentRow, value: string) => {
    setRows(current => current.map((row, i) => i === index ? { ...row, [field]: value } : row));
  };

  const save = async (event: React.FormEvent) => {
    event.preventDefault();
    if (saving) return;
    const parsed = schoolRegistrationSchema.safeParse({
      name, enrollments: rows.map(row => ({ level: row.level, count: row.count.trim() === "" ? NaN : Number(row.count) })),
    });
    if (!parsed.success) {
      setError(parsed.error.issues[0]?.message || "Check the school details");
      return;
    }
    setSaving(true);
    setError("");
    try {
      const { error: saveError } = await supabase.rpc("register_school", {
        school_name_input: parsed.data.name, enrollments: parsed.data.enrollments,
      });
      if (saveError) {
        setError(saveError.code === "23505" ? "This school is already registered." : saveError.message);
        return;
      }
      toast.success("School registered successfully");
      setOpen(false);
      setName("");
      setRows([{ level: "Secondary 1", count: "" }]);
      await onRegistered();
    } catch {
      setError("Unable to register the school. Please try again.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <Dialog open={open} onOpenChange={value => { if (!saving) { setOpen(value); setError(""); } }}>
      <DialogTrigger asChild><Button><School className="mr-2 h-4 w-4" />Register School</Button></DialogTrigger>
      <DialogContent className="max-h-[85vh] overflow-y-auto">
        <DialogHeader><DialogTitle>Register a New School</DialogTitle></DialogHeader>
        <form onSubmit={save} className="space-y-5">
          <fieldset disabled={saving} className="space-y-5">
            <div className="space-y-2">
              <Label htmlFor="school-name">School Name</Label>
              <Input id="school-name" value={name} onChange={e => setName(e.target.value)} maxLength={200} required />
            </div>
            <div className="space-y-3">
              {rows.map((row, index) => (
                <div key={index} className="grid grid-cols-[minmax(0,1fr)_minmax(0,1fr)_2.5rem] items-end gap-2">
                  <div className="space-y-2">
                    <Label htmlFor={`school-level-${index}`}>Level</Label>
                    <select id={`school-level-${index}`} value={row.level} onChange={e => updateRow(index, "level", e.target.value)} className="h-10 w-full rounded-md border border-input bg-background px-2 text-sm">
                      {schoolLevels.map(level => <option key={level} value={level} disabled={rows.some((r, i) => i !== index && r.level === level)}>{level}</option>)}
                    </select>
                  </div>
                  <div className="space-y-2">
                    <Label htmlFor={`school-count-${index}`}>Students</Label>
                    <Input id={`school-count-${index}`} type="number" min="0" max="2147483647" step="1" required value={row.count} onChange={e => updateRow(index, "count", e.target.value)} />
                  </div>
                  <Button type="button" variant="ghost" size="icon" title="Remove level" aria-label={`Remove level ${index + 1}`} disabled={rows.length === 1} onClick={() => setRows(current => current.filter((_, i) => i !== index))}><Trash2 className="h-4 w-4" /></Button>
                </div>
              ))}
              <Button type="button" variant="outline" disabled={rows.length === schoolLevels.length} onClick={() => {
                const next = schoolLevels.find(level => !rows.some(row => row.level === level));
                if (next) setRows(current => [...current, { level: next, count: "" }]);
              }}><Plus className="mr-2 h-4 w-4" />Add Level</Button>
            </div>
          </fieldset>
          {error && <p role="alert" className="text-sm text-destructive">{error}</p>}
          <div className="flex justify-end gap-2">
            <Button type="button" variant="outline" disabled={saving} onClick={() => setOpen(false)}>Cancel</Button>
            <Button type="submit" disabled={saving}>{saving && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}{saving ? "Registering…" : "Save School"}</Button>
          </div>
        </form>
      </DialogContent>
    </Dialog>
  );
}