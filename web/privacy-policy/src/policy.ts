import {
  Baby,
  Cloud,
  History,
  Library,
  type LucideIcon,
  Share2,
  ShieldCheck,
  Smartphone,
  Trash2,
} from 'lucide-react';

export const sections = [
  { id: 'on-device', icon: Smartphone },
  { id: 'library', icon: Library },
  { id: 'selected-text', icon: Share2 },
  { id: 'backup', icon: Cloud },
  { id: 'permissions', icon: ShieldCheck },
  { id: 'retention', icon: Trash2 },
  { id: 'children', icon: Baby },
  { id: 'changes', icon: History },
] as const satisfies readonly { id: string; icon: LucideIcon }[];

export type SectionId = (typeof sections)[number]['id'];

export const dataExits = ['library', 'selected-text', 'backup'] as const satisfies readonly SectionId[];

export const contactEmail = 'freyzan2006@gmail.com';
