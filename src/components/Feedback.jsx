import { useState } from "react";
import { MessageSquare } from "lucide-react";
import { useLocation } from "react-router-dom";
import { Field, Modal, StarInput } from "./ui";
import { useStore, useToast } from "../store/StoreContext";

const categories = [
  { id: "bug", label: "Ada yang error" },
  { id: "saran", label: "Saran fitur" },
  { id: "tampilan", label: "Tampilan" },
  { id: "lainnya", label: "Lainnya" },
];

/** Tombol + formulir masukan untuk penguji. Tersimpan di database dan dibaca admin. */
export function FeedbackButton() {
  const { actions } = useStore();
  const toast = useToast();
  const { pathname } = useLocation();
  const [open, setOpen] = useState(false);
  const [category, setCategory] = useState("saran");
  const [rating, setRating] = useState(0);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  const close = () => { setOpen(false); setError(""); };
  const send = async () => {
    if (message.trim().length < 5) return setError("Tulis masukan minimal 5 karakter.");
    setBusy(true);
    const ok = await actions.submitFeedback({ category, rating, message: message.trim(), page: pathname });
    setBusy(false);
    if (!ok) return;
    toast("Terima kasih! Masukanmu sudah kami terima.");
    setMessage(""); setRating(0); close();
  };

  return (
    <>
      <button onClick={() => setOpen(true)} className="flex w-full cursor-pointer items-center justify-center gap-2 rounded-xl bg-white/10 px-3 py-2 text-xs font-bold text-white transition hover:bg-white/20">
        <MessageSquare size={14} /> Beri masukan
      </button>
      <Modal open={open} onClose={close} title="Beri masukan" size="sm"
        footer={<><button className="btn btn-ghost" onClick={close}>Batal</button><button className="btn btn-primary" disabled={busy} onClick={send}>{busy ? "Mengirim…" : "Kirim"}</button></>}>
        <div className="space-y-4">
          <div className="grid grid-cols-2 gap-2" role="radiogroup" aria-label="Jenis masukan">
            {categories.map((c) => (
              <button key={c.id} type="button" role="radio" aria-checked={category === c.id} onClick={() => setCategory(c.id)}
                className={`cursor-pointer rounded-xl border px-3 py-2 text-sm font-semibold transition ${category === c.id ? "border-navy-900 bg-navy-900 text-white" : "border-navy-200 text-navy-700 hover:bg-navy-50"}`}>
                {c.label}
              </button>
            ))}
          </div>
          <Field label="Pengalamanmu secara umum (opsional)"><StarInput value={rating} onChange={setRating} /></Field>
          <Field label="Ceritakan" error={error} required>
            <textarea className="input min-h-28" maxLength={1000} value={message} onChange={(e) => setMessage(e.target.value)} placeholder="Apa yang kamu coba, apa yang terjadi, dan apa yang kamu harapkan?" />
          </Field>
          <p className="text-xs text-navy-500">Halaman yang sedang dibuka (<code>{pathname}</code>) ikut tercatat untuk membantu kami menelusuri.</p>
        </div>
      </Modal>
    </>
  );
}
