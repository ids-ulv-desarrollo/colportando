import { Activity01Icon, Add01Icon, Analytics01Icon, ArrowDown01Icon, ArrowLeft01Icon, ArrowRight01Icon, Building03Icon, Calendar01Icon, Cancel01Icon, CheckListIcon, Clock01Icon, ComputerIcon, ComputerUserIcon, CreditCardIcon, DashboardSquare02Icon, Delete02Icon, Edit03Icon, EyeClosedIcon, EyeIcon, File01Icon, File02Icon, Home07Icon, LandmarkIcon, LockKeyIcon, LockPasswordIcon, Logout01Icon, Mail01Icon, Menu04Icon, MoneyReceive01Icon, Moon02Icon, MoreHorizontalIcon, Notification01Icon, Search01Icon, Settings01Icon, ShieldCheckIcon, SignpostIcon, Sun03Icon, Tick01Icon, UserBlock01Icon, UserGroupIcon, UserIcon, UserTime02Icon } from '@hugeicons/core-free-icons';
import { HugeiconsIcon } from '@hugeicons/react';

export interface IconProps {
  size?: number;
  color?: string;
  className?: string;
}

// Catálogo centralizado de íconos web usando HugeIcons exclusivamente.
export const AppIcon = {
  home: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Home07Icon} size={size} color={color} className={className} />
  ),
  dashboard: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={DashboardSquare02Icon} size={size} color={color} className={className} />
  ),
  person: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={UserIcon} size={size} color={color} className={className} />
  ),
  email: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Mail01Icon} size={size} color={color} className={className} />
  ),
  password: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={LockPasswordIcon} size={size} color={color} className={className} />
  ),
  visibility: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={EyeIcon} size={size} color={color} className={className} />
  ),
  visibilityOff: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={EyeClosedIcon} size={size} color={color} className={className} />
  ),
  notifications: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Notification01Icon} size={size} color={color} className={className} />
  ),
  search: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Search01Icon} size={size} color={color} className={className} />
  ),
  add: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Add01Icon} size={size} color={color} className={className} />
  ),
  edit: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Edit03Icon} size={size} color={color} className={className} />
  ),
  delete: ({ size = 20, color = 'var(--color-error)', className }: IconProps = {}) => (
    <HugeiconsIcon icon={Delete02Icon} size={size} color={color} className={className} />
  ),
  cancel: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Cancel01Icon} size={size} color={color} className={className} />
  ),
  done: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Tick01Icon} size={size} color={color} className={className} />
  ),
  logout: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Logout01Icon} size={size} color={color} className={className} />
  ),
  settings: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Settings01Icon} size={size} color={color} className={className} />
  ),
  lockOutline: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={LockKeyIcon} size={size} color={color} className={className} />
  ),
  noAccounts: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={UserBlock01Icon} size={size} color={color} className={className} />
  ),
  arrowRight: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={ArrowRight01Icon} size={size} color={color} className={className} />
  ),
  arrowLeft: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={ArrowLeft01Icon} size={size} color={color} className={className} />
  ),
  sun: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Sun03Icon} size={size} color={color} className={className} />
  ),
  moon: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Moon02Icon} size={size} color={color} className={className} />
  ),
  systemTheme: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={ComputerIcon} size={size} color={color} className={className} />
  ),
  arrowDown: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={ArrowDown01Icon} size={size} color={color} className={className} />
  ),
  menu: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Menu04Icon} size={size} color={color} className={className} />
  ),
  moreHoriz: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={MoreHorizontalIcon} size={size} color={color} className={className} />
  ),
  calendar: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Calendar01Icon} size={size} color={color} className={className} />
  ),
  document: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={File02Icon} size={size} color={color} className={className} />
  ),
  report: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={File01Icon} size={size} color={color} className={className} />
  ),
  club: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Building03Icon} size={size} color={color} className={className} />
  ),
  landmark: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={LandmarkIcon} size={size} color={color} className={className} />
  ),
  campaign: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={SignpostIcon} size={size} color={color} className={className} />
  ),
  groups: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={UserGroupIcon} size={size} color={color} className={className} />
  ),
  participants: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={UserGroupIcon} size={size} color={color} className={className} />
  ),
  trainings: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={ComputerUserIcon} size={size} color={color} className={className} />
  ),
  tracking: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={CheckListIcon} size={size} color={color} className={className} />
  ),
  history: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={UserTime02Icon} size={size} color={color} className={className} />
  ),
  supervision: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Analytics01Icon} size={size} color={color} className={className} />
  ),
  credit: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={CreditCardIcon} size={size} color={color} className={className} />
  ),
  deposits: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={MoneyReceive01Icon} size={size} color={color} className={className} />
  ),
  trial: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Clock01Icon} size={size} color={color} className={className} />
  ),
  audit: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={Activity01Icon} size={size} color={color} className={className} />
  ),
  shield: ({ size = 20, color, className }: IconProps = {}) => (
    <HugeiconsIcon icon={ShieldCheckIcon} size={size} color={color} className={className} />
  ),
};
