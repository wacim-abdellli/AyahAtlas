import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'AyahAtlas Studio — أطلس الآيات | استوديو المراجعة والتحرير',
  description: 'Internal content, mind map layout, multi-riwaya alignment, and validation review studio for AyahAtlas.',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ar" dir="rtl">
      <body>{children}</body>
    </html>
  );
}
