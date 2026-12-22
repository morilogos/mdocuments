interface BrandMarkProps {
  readonly size?: number;
}

export function BrandMark({ size = 36 }: BrandMarkProps) {
  return (
    <svg className="brand-mark" width={size} height={size} viewBox="0 0 64 64" aria-hidden="true" focusable="false">
      <rect width="64" height="64" rx="14" />
      <path className="brand-mark__glyph" d="M14 44V20h5.5L26 31l6.5-11H38v24h-5.5V31l-6.5 10.5L19.5 31v13z" />
      <path className="brand-mark__line" d="M42 20h6l4 4v20H42z" strokeWidth="2.6" strokeLinejoin="round" />
      <path className="brand-mark__line" d="M45 31h4M45 35h4M45 39h3" strokeWidth="2.2" strokeLinecap="round" />
    </svg>
  );
}
