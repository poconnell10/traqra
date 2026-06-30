import { forwardRef } from 'react'
import { Slot } from '@radix-ui/react-slot'
import { cva, type VariantProps } from 'class-variance-authority'
import { cn } from '@/shared/lib/utils'

/**
 * Button primitive (§3.4 component conventions).
 *   primary    — gold background, navy text, navy hover (Primary CTA)
 *   secondary  — navy surface
 *   destructive — danger red; always pair with a confirmation dialog
 *   ghost/outline — low-emphasis
 */
const buttonVariants = cva(
  'inline-flex items-center justify-center gap-2 rounded-md font-sans font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-gold disabled:pointer-events-none disabled:opacity-50',
  {
    variants: {
      variant: {
        primary: 'bg-gold text-navy hover:bg-navy hover:text-white',
        secondary: 'bg-navy text-white hover:bg-navy-light',
        destructive: 'bg-danger text-white hover:opacity-90',
        outline: 'border border-gray-100 bg-white text-navy hover:bg-gold-light',
        ghost: 'text-navy hover:bg-gold-light',
      },
      size: {
        sm: 'h-8 px-3 text-sm',
        md: 'h-10 px-4 text-sm',
        lg: 'h-11 px-6 text-base',
      },
    },
    defaultVariants: { variant: 'primary', size: 'md' },
  },
)

export interface ButtonProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement>,
    VariantProps<typeof buttonVariants> {
  asChild?: boolean
}

export const Button = forwardRef<HTMLButtonElement, ButtonProps>(
  ({ className, variant, size, asChild = false, ...props }, ref) => {
    const Comp = asChild ? Slot : 'button'
    return <Comp ref={ref} className={cn(buttonVariants({ variant, size }), className)} {...props} />
  },
)
Button.displayName = 'Button'
