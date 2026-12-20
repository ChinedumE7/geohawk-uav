% GeoHawk final analysis script (ASCENDE, Group 9, AERE 2610).
% Transcribed from Appendix 9.1 of docs/Final_Project_Report_ASCENDE.pdf.
% Requires XFLR5 polar exports alphavalues.txt, clvalues.txt, cdvalues.txt (not included).
% A stand-alone Python port that needs no data files is in ../python/geohawk_performance.py.
%{
AER_E 2610 Semester Project Chinedum Jr Echedom, Teerth Mittal, Wesley Johnson, Ethan
Yakorsky
This script is a combination of scripts of all Project Parts for the AER_E
2610 Semester Long Project
%}
clear,clc,clf
disp("Mach number and Reynold's number will be calculated based off cruise conditions(altitude and velocity) and wings' average chord length")
% calculate cruise velocity
Y = 1.4;
cruiseVelocity = 18; % m/s
temperature = 287.6333;
% K,standard atmosphere near cruise altitude
gasConstant = 287.05; % J/(kg*K)
speedOfSound = sqrt(Y * gasConstant * temperature);
machNumber = cruiseVelocity / speedOfSound;
% Calculate air density and Reynolds number using cruise conditions
airDensity = 1.21609;
averageChord = 0.35;
dynamicViscosity = 0.00001787;
reynoldsNumber = (airDensity * cruiseVelocity * averageChord) / dynamicViscosity;
fprintf('Speed of sound: %.2f m/s\nMach number: %.4f\nReynolds number: %.3e\n', ...speedOfSound, machNumber, reynoldsNumber);
% Import XFLR5 polar data and plot the lift and drag characteristics
% alpha, cl, cd are imported from text files
alpha_values = load ('alphavalues.txt');
clValues = load('clvalues.txt');
cdValues = load('cdvalues.txt');
figure;
plot(alpha_values, clValues, 'o-', 'LineWidth', 1.2);
grid on;
xlabel('\alpha (deg)'); ylabel('C_l');
title('Lift Coefficient vs. Angle of Attack');
figure;
plot(clValues, cdValues, 'o-', 'LineWidth', 1.2);
grid on;
xlabel('C_l'); ylabel('C_d');
title('Drag Polar');
% find cd,0
% Estimate zero-lift drag coefficient and induced-drag factor
c_d0 = min(cdValues);
dragFit = polyfit(clValues.^2, cdValues, 1);
% Create linearized form and plot it
% cl_max = Max cl, stallAngle = angle of attack at stall, a_0 = slope of
% line of best fit, b= y-intercept of line of best fit, AoA_l0 = zero-lift
% angle of attack, a_stall_linear = slope of linearized form
cl_max = max(clValues);
[maxCl, maxClIndex] = max(clValues);
stallAngle = alpha_values(maxClIndex);
fprintf('The 2D Lift Stall Angle; %.3f degrees\n',stallAngle)
% create a line of best fit for the cl-angle of attack plot (the linear
% region)
cl_min = min(clValues);
linearRegion = (clValues >= clValues(14) & clValues <= clValues(22)) &...
(alpha_values >= -2 & alpha_values <= 6);
linearFit = polyfit(alpha_values(linearRegion), clValues(linearRegion), 1);
a_0 = linearFit(1);
b = linearFit(2);
AoA_l0 = -b / a_0;
fprintf('Maximum C_l: %.3f at alpha = %.2f deg\n', cl_max, stallAngle);
fprintf('Linear lift-curve slope: %.4f per degree\nZero-lift angle: %.2f deg\n',a_0,AoA_l0);
% create line of best fit equation
fprintf('linearized 2d lift equation = ')
fprintf('y = %.3f x + % .3f\n', a_0,b)
% Plot the linearized 2D lift curve on the current 2d-lift curve
alphaFit = alpha_values(linearRegion);
clFit = polyval(linearFit,alphaFit);
figure;
plot(alpha_values, clValues, 'o', alphaFit, clFit, '-', 'LineWidth', 1.2);
grid on;
xlabel('\alpha (deg)'); ylabel('C_l');
title('Linearized 2D Lift Curve');
legend('XFLR5 data', 'Linear fit', 'Location', 'best');
% Estimate 3D wing lift-curve slope using finite-wing theory
t_c_percent = 9.96;
if t_c_percent <= 1
t_c = t_c_percent; % User entered 0.12
else
t_c = t_c_percent / 100; % User entered something like 12
end
span = 4.1;
wingArea = span*averageChord;
aspectRatio = span^2 / wingArea;
oswaldEfficiency = 1.78 * (1 - 0.045 * (aspectRatio^0.68)) - 0.64;
liftCurveSlope3D = a_0 / (1 + (a_0 *57.3) / (pi * oswaldEfficiency *aspectRatio));
fprintf('3D lift-curve slope: %.4f per degree\n', liftCurveSlope3D);
CL_max = (cl_max*liftCurveSlope3D)/a_0;
fprintf('The 3D Maximum Coefficient of Lift is: %.2f\n',CL_max)
stallAngle3D = (CL_max/liftCurveSlope3D) + AoA_l0;
fprintf('The stall angle according to the 3D lift curve: %.2f deg\n',stallAngle3D)
alpha3D = linspace(min(alpha_values),stallAngle3D,100);
CL3D = liftCurveSlope3D*(alpha3D - AoA_l0);
figure;
plot(alpha3D,CL3D,'-','LineWidth',1.2)
%Induced Drag Factor K
K = 1/(pi*oswaldEfficiency*aspectRatio);
fprintf('Induced Drag Factor K: %.5f\n',K)
%comparing 2D and 3D lift curves
% y = 0.104 x + 0.461
x=[-4.5 9.74523];
y = 0.104*x + 0.461;
figure;
plot(alpha_values,clValues,'o','LineWidth',1.2)
hold on
plot(alphaFit,clFit,'r-','LineWidth',1.5)
plot(alpha3D,CL3D,'k--','LineWidth',1.5)
plot(x,y,'r-')
grid on
xlabel('Angle of Attack (in deg)')
ylabel('Coefficient of Lift')
title('Comparison of 2D vs 3D Wing Lift Curves')
legend('XFLR5 2D Wing Analysis Data','2D Linear fit with small domain','3D LinearFit','2D Linear Fit')
hold off
%Drag Buildup
isTurbulent = input('Is the flow turbulent? (y/n, default is y): ', 's');
if isempty(isTurbulent) || lower(isTurbulent) == 'y'
Cf_wing = 0.455 / ((log10(reynoldsNumber)^2.58) * ((1 + 0.144 * machNumber^2)^0.65));
else
Cf_wing = 1.328 / sqrt(reynoldsNumber);
end
fprintf('Skin Friction Coefficient for the 3D wing: %.5f\n',Cf_wing)
% Input (x/c) (chordwise location of max thickness point), thickness
% ratio, previously calculated Mach number, and sweepback angle
% Then calculate form factor ( FF)
xThickness_percent = 26.6;
if xThickness_percent <= 1
xThickness = xThickness_percent; % User already entered a decimal like 0.30
else
xThickness = xThickness_percent / 100; % User entered something like 30
end
sweepAngle = 0;
FF = (1 + ((0.6/xThickness)*t_c) + 100*(t_c^4)) * ...
(1.34*(machNumber^0.18)*(cosd(sweepAngle)^0.28));
fprintf('Form factor: %.4f\n', FF);
Q = 1;
S_exposed_wing = 1.435;
% Calculate S_wet using S_exposed
S_wet_wing = (1.977+(0.52*t_c))*S_exposed_wing; % Approximate wetted area for both wing surfaces
CD_0_wing = (Cf_wing*FF*Q*S_wet_wing)/wingArea ;
% Calculate total drag coefficient including induced drag
alphaForDrag = 4.77;
CL_forDrag = liftCurveSlope3D * (alphaForDrag - AoA_l0);
CD_induced = K * CL_forDrag^2;
% Calculate drag estimates for fuselage
A_top = 0.26767804;
A_side = 0.26754051;
S_wet_fuselage = 3.4*((A_top+A_side)/2);
% calculate fuselage form factor
l_fuselage = 1.15;
A_max_fuselage = 0.10390439;
d_fuselage = ((4*A_max_fuselage)/pi)^(1/2);
f = l_fuselage / d_fuselage;
% calculate cf for fuselage using the already calculated reynolds number
% and mach number
% calculate reynolds number for the fuselage
re_fuse = (airDensity*cruiseVelocity*l_fuselage)/dynamicViscosity;
cf_fuselage = 0.455/((log10(re_fuse)^2.58)*(1+0.144*machNumber^2)^0.65);
fuselageInterferenceFactor = 1;
fuselageFormFactor = (0.9 +(5/(f^1.5))+(f/400));
CD_0_fuselage = (cf_fuselage * fuselageFormFactor * fuselageInterferenceFactor *S_wet_fuselage) / wingArea;
fprintf('Fuselage parasite drag coefficient: %.5f\n', CD_0_fuselage);
%Calculating parasite drag due to tail
l_tail = 0.29;
xThickness_tail = 0.3;
t_c_tail = 0.12;
sweepback_angle_tail = 0.6;
re_tail = (airDensity*cruiseVelocity*l_tail)/dynamicViscosity;
tail_form_factor = (1 + ((0.6/xThickness_tail)*t_c_tail) + 100*(t_c_tail^4)) * ...
(1.34*(machNumber^0.18)*(cosd(sweepback_angle_tail)^0.28));
tail_interference_factor = 1;
cf_tail = 0.455/((log10(re_tail)^2.58)*(1+0.144*machNumber^2)^0.65);
S_exposed_tail = 0.64;
S_wet_tail = (1.977+(0.52*t_c_tail))*S_exposed_tail;
CD_0_tail = (cf_tail*tail_interference_factor*tail_form_factor*S_wet_tail)/wingArea;
fprintf('Tail parasite drag coefficient: %.5f\n', CD_0_tail)
%Calculating Parasite drag due to landing gear and other fittings such as
%struts, wires, flat spring gear leg, etc
wheel = 0.25;
strut = 0.05;
wheel_interference = 1;
strut_interference = 1.5;
landing_gear_assemblies = 3;
S_frontal_wheel = 0.00495517;
S_frontal_rod = 0.00136527;
CD_0_wheel = (landing_gear_assemblies*wheel*S_frontal_wheel*wheel_interference)/wingArea;
CD_0_strut = (landing_gear_assemblies*strut*S_frontal_rod*strut_interference)/wingArea;
CD_0_landing_gear = CD_0_wheel + CD_0_strut;
CD_0_Total = CD_0_wing + CD_0_landing_gear + CD_0_tail + CD_0_fuselage;
CD_total = CD_0_Total + CD_induced;
fprintf('Total parasite drag coefficient: %.5f\n', CD_0_Total);
fprintf('Induced drag coefficient: %.5f\n', CD_induced);
fprintf('Total drag coefficient: %.5f\n', CD_total);
% Generate updated lift curve for entire aircraft and drag polar
% Use the already calculated 3d lift values and imported angle of attack
alphaRange = alpha_values;
CL_aircraft = liftCurveSlope3D .* (alphaRange - AoA_l0);
CD_aircraft = CD_0_Total + K .* CL_aircraft.^2;
plot(CD_aircraft, CL_aircraft, 'LineWidth', 1.5);
xlabel('C_D'); ylabel('C_L'); grid on;
% Plot the aircraft drag polar with the current operating point
hold on;
plot(CD_total, CL_forDrag, 'ro', 'MarkerFaceColor', 'r');
legend('Aircraft drag polar', 'Selected operating point', 'Location', 'best');
hold off;
%PROJECT PART D UPDATED SCRIPT
%calculating stall velocity
mass = 16.826;
weight = mass*9.81;
stall_velocity = ((2*weight)/(airDensity*wingArea*CL_max))^(1/2);
fprintf('The stall velocity is: %.3f m/s \n',stall_velocity)
voltage = 45.6;
battery_capacity = 40;
battery_usable_fraction = 0.8;
usable_energy = voltage*battery_capacity*battery_usable_fraction*3600; %this converts usable energy from Wh to joules
motor_efficiency = 0.85;
propeller_efficiency = 0.7;
optimal_velocity_max_endurance =(((2*weight)/(airDensity*wingArea))*((K/(3*CD_0_Total))^(1/2)))^(1/2);
if optimal_velocity_max_endurance < stall_velocity
CL_cruise = (2*weight)/(airDensity*(cruiseVelocity^2)*wingArea);
CD = CD_0_Total + (K*(CL_cruise^2));
endurance_at_cruise =(usable_energy*motor_efficiency*propeller_efficiency*((airDensity*wingArea)^(1/2))*((CL_cruise^(3/2))/(CD)))/((2^(1/2))*weight^(3/2));
fprintf('The optimal velocity for achieving max endurance was less than the stall velocity. Therefore, endurance at proposed cruise velocity (18 m/s) was calculated. Endurance at cruise velocity is: %.3f s\n',endurance_at_cruise)
else
fprintf('The optimal velocity to fly at to maximize endurance is: %.3f m/s\n',optimal_velocity_max_endurance)
CL32_CD_max = 0.25*((3/(K*(CD_0_Total)^(1/3)))^(3/4));
max_endurance =(usable_energy*motor_efficiency*propeller_efficiency*((airDensity*wingArea)^(1/2))*(CL32_CD_max))/((2^(1/2))*weight^(3/2));
fprintf('The maximum endurance of the GeoHawk in cruise conditions is: %.3f s\n',max_endurance)
end
optimal_velocity_max_range =(((2*weight)/(airDensity*wingArea))*((K/(CD_0_Total))^(1/2)))^(1/2);
if optimal_velocity_max_range < stall_velocity
CL_cruise = (2*weight)/(airDensity*(cruiseVelocity^2)*wingArea);
CD = CD_0_Total + (K*(CL_cruise^2));
range_at_cruise =(usable_energy*motor_efficiency*propeller_efficiency*CL_cruise)/(weight*CD);
fprintf('The optimal velocity for achieving max range was less than the stall velocity. Therefore, range at proposed cruise velocity was calculated. Range at cruise velocity is: %.3f\n',range_at_cruise)
else
fprintf('The optimal velocity to achieve maximum range is: %.3f m/s \n',optimal_velocity_max_range)
CL_CD_max = (1/(4*K*CD_0_Total))^(1/2);
max_range = (usable_energy*motor_efficiency*propeller_efficiency*CL_CD_max)/weight;
fprintf('The maximum range at cruise conditions is: %.3f m\n',max_range)
end
% calculate thrust required and power required at steady level flight
thrustRequired =(0.5*airDensity*(optimal_velocity_max_range^2)*wingArea*CD_0_Total)+((2*K*weight^2)/(airDensity*(optimal_velocity_max_range^2)*wingArea));
powerRequired = thrustRequired * optimal_velocity_max_range;
fprintf('Thrust required in steady level flight: %.3f N\n', thrustRequired);
fprintf('Power required in steady level flight: %.3f W\n', powerRequired);
current_draw_cruise = 2.77;
current_max = 41.5;
number_motors = 2;
electric_power_in = number_motors*current_draw_cruise*voltage;
powertrain_efficiency = (powerRequired)/(electric_power_in);
fprintf('The powertrain efficiency of the propulsion system: %.3f\n',powertrain_efficiency)
h_base = 0;
t_base = 288.16;
a1 = (-6.5*10^(-3));
R = 287;
g = 9.81;
density_base = 1.225;
pressure_base = 101325;
h1 = [0:1:11000];
h2 = [11001:1:25000];
t1 = t_base + a1*(h1-h_base);
p1 = pressure_base.*((t1/t_base).^(-g/(a1*R)));
d1 = p1./(R*t1);
t2 = t1(end)*ones(size(h2));
p2 = p1(end)*exp((-g./(R*t2)).*(h2-11000));
d2 = p2./(R*t2);
h = [h1,h2];
temperature = [t1,t2];
density = [d1,d2];
pressure = [p1,p2];
Power_A = current_max*motor_efficiency*propeller_efficiency*voltage;
Power_A_dens_alt = Power_A*((density/density_base).^1);
stall_velocity_dens_alt = ((2*weight)./(density*wingArea*CL_max)).^(1/2);
Power_req_cruise =((0.5*density*(optimal_velocity_max_range^2)*wingArea*CD_0_Total)+((2*K*weight^2)./(density*(optimal_velocity_max_range^2)*wingArea)))*optimal_velocity_max_range;
P_excess_cruise = Power_A_dens_alt - Power_req_cruise;
R_C_cruise_velocity = P_excess_cruise/weight;
i = 1;
while R_C_cruise_velocity(i) >= 0
i = i+1;
end
j = 1;
while R_C_cruise_velocity(j) >= (100*0.3048)/60
j = j+1;
end
plot(h(1:i),R_C_cruise_velocity(1:i),'r','LineWidth',2)
hold on
service_ceiling = h(j)*ones(size(R_C_cruise_velocity(1:i)));
absolute_ceiling = h(i)*ones(size(R_C_cruise_velocity(1:i)));
plot(service_ceiling(1:i),R_C_cruise_velocity(1:i),'b','LineWidth',2)
plot(absolute_ceiling(1:i),R_C_cruise_velocity(1:i),'g','LineWidth',2)
xline(76.2,'k','LineWidth',2)
fprintf('The service ceiling of the GeoHawk is: %g km\n',h(j)/1000)
fprintf('The absolute ceiling of the GeoHawk is: %g km\n',h(i)/1000)
xlabel('Altitude (in m)','FontSize',18)
ylabel('Rate of Climb at Optimal Velocity for Max Range','FontSize',18)
title('Rate of Climb as a function of altitude at Optimal Velocity for Maximum Range','FontSize',18)
legend('Rate of Climb','Service Ceiling','Absolute Ceiling','Cruise Altitude','FontSize',18)
V_R_C_max = (((K/(3*CD_0_Total))^(1/2))*(2*weight)./(density*wingArea)).^(1/2);
hold off
figure;
hold on
plot(h,V_R_C_max)
plot(h,stall_velocity_dens_alt)
legend('Stall Velocity','Velocity for Maximum Rate of Climb')
hold off
if stall_velocity_dens_alt(1) < V_R_C_max(1) %can use any value since both scale with density in the same way
disp('Stall Velocity is lower than Velocity for Max Rate of Climb. Fly at Velocity for Max Rate of Climb')
elseif stall_velocity_dens_alt(1) > V_R_C_max(1) %can use any value since both scale with density in the same way
disp('Stall Velocity is greater than Velocity for Max Rate of Climb. Must fly faster than Stall Velocity')
end
fprintf('The service ceiling of the GeoHawk is: %g km\n',h(j)/1000)
fprintf('The absolute ceiling of the GeoHawk is: %g km\n',h(i)/1000)
figure;
hold on
plot(h,Power_req_cruise,'ro','LineWidth',1.5)
plot(h,Power_A_dens_alt,'ko','LineWidth',1.5)
plot(h,P_excess_cruise,'bo','LineWidth',1.5)
legend('Power Required for Steady Level Flight as a function of altitude','Power Available','Excess Power Available')
xlabel('Altitude in (m)')
ylabel('Power (in Watts)')
title('Power as a function of altitude')
hold off
figure;
plot(h,R_C_cruise_velocity,'r--','LineWidth',1.5)
xlabel('Altitude (in m)')
ylabel('Rate of climb at constant cruise velocity as a function of altitude')
title('Rate of Climb at cruise velocity as a function of altitude')
figure;
V_R_C_max = (((K/(3*CD_0_Total))^(1/2))*(2*weight)./(density*wingArea)).^(1/2);
Power_req_R_C_max =((0.5*density.*(V_R_C_max.^2).*wingArea*CD_0_Total)+((2*K*weight^2)./(density.*(V_R_C_max.^2)*wingArea))).*V_R_C_max;
P_excess_R_C_max = Power_A_dens_alt - Power_req_R_C_max;
R_C_max = P_excess_R_C_max/weight;
hold on
plot(h,Power_req_R_C_max,'ro','LineWidth',1.5)
plot(h,Power_A_dens_alt,'ko','LineWidth',1.5)
plot(h,P_excess_R_C_max,'bo','LineWidth',1.5)
legend('Power Required for Maximum Rate of Climb','Power Available as a function of altitude','Excess Power Available')
xlabel('Altitude (in m)')
ylabel('Power (in Watts')
title('Power as a function of altitude')
hold off
figure;
hold on
plot(h,R_C_max,'r--','LineWidth',1.5)
xlabel('Altitude (in m)')
ylabel('Maximum Rate of Climb at velocity of maximum rate of climb')
title('Maximum Rate of Climb as a function of altitude')
i = 1;
while R_C_max(i) >= 0
i = i+1;
end
j = 1;
while R_C_max(j) >= (100*0.3048)/60
j = j+1;
end
plot(h(1:i),R_C_max(1:i),'r','LineWidth',2)
hold on
service_ceiling = h(j)*ones(size(R_C_max(1:i)));
absolute_ceiling = h(i)*ones(size(R_C_max(1:i)));
plot(service_ceiling(1:i),R_C_max(1:i),'b','LineWidth',2)
plot(absolute_ceiling(1:i),R_C_max(1:i),'k','LineWidth',2)
hold off
figure;
%Project Part F Updated Script
n_positive_struc = 3.8;
n_negative_struc = -1.52;
CL_min = -0.25688;
V_star = sqrt((2*n_positive_struc*weight)/(density_base*CL_max*wingArea));
fprintf('The V* velocity is: %g m/s\n',V_star)
vlow = linspace(0,100,50);
n_aero_positive = (0.5*density_base.*(vlow.^2)*wingArea*CL_max)/weight;
n_aero_negative = (0.5*density_base.*(vlow.^2)*wingArea*CL_min)/weight;
plot(vlow,n_aero_positive,'k')
hold on
plot(vlow,n_aero_negative,'k')
xline(V_star,'k')
yline(0)
yline(n_positive_struc,'k')
yline(-1,'k')
yline(1,'k')
yline(min(n_aero_negative))
cruiseVelocity_EAS = optimal_velocity_max_range*sqrt(airDensity/density_base);
vmid = linspace(V_star,cruiseVelocity_EAS,50);
V_D = 44;
fprintf('The V_D velocity is: %g m/s\n',V_D)
vhigh = linspace(cruiseVelocity_EAS,V_D,50);
xline(max(V_D))
xlim([0 V_D*1.5])
ylim([-3 n_positive_struc+1])
figure;
V_s = sqrt((2*weight*1)/(density_base*CL_max*wingArea));
n_negative_star = -1;
V_negative_aero = sqrt((2*weight*n_negative_star)/(density_base*CL_min*wingArea));
V_negative_end = sqrt((2*weight*n_negative_struc)/(density_base*CL_min*wingArea));
V_start = linspace(V_s,V_star,50);
V_inverted = linspace(V_negative_aero,V_negative_end,50);
n_pos_curve = (0.5*density_base*(V_start.^2)*wingArea*CL_max)/weight;
n_neg_curve = (0.5*density_base*(V_inverted.^2)*wingArea*CL_min)/weight;
plot(vlow,n_aero_positive,'b--','LineWidth',1.5)
hold on
plot(vlow,n_aero_negative,'g--','LineWidth',1.5)
xline(V_star,'m--','LineWidth',1.5)
xline(V_D,'k--','LineWidth',1.5)
xline(cruiseVelocity_EAS,'c--','LineWidth',1.5)
yline(n_positive_struc,'r--','LineWidth',1.5)
yline(n_negative_struc,'r--','LineWidth',1.5)
yline(n_negative_star,'r--','LineWidth',1.5)
plot(V_start,n_pos_curve,'k','LineWidth',2.5)
plot(V_start,n_pos_curve,'k','LineWidth',2.5)
plot([V_star V_D],[n_positive_struc n_positive_struc],'k','LineWidth',2.5) %plots horizontal line from V_star to V_D
plot(V_inverted,n_neg_curve,'k','LineWidth',2.5)
plot([V_negative_end V_D],[n_negative_struc n_negative_struc],'k','LineWidth',2.5)
plot([V_D V_D],[n_negative_struc n_positive_struc],'k','LineWidth',2.5)
plot([V_s(1) V_s(1)],[0 n_pos_curve(1)],'k','LineWidth',2.5)
plot([V_negative_aero V_negative_aero],[n_negative_star 0],'k','LineWidth',2.5)
plot([V_s(1) V_negative_aero],[0 0],'k','LineWidth',2.5)
yline(0,'k--','LineWidth',1.2)
xlabel('Equivalent Airspeed (in m/s)')
ylabel('Load Factor (n)')
title('V-n diagram for the GeoHawk')
xlim([10 50])
ylim([-3 n_positive_struc+3])
legend('Positive Load Factor (n)','Negative Load Factor (n)','V*','Never Exceed Velocity','Equivalent Cruise Velocity','Positive Structural Load Factor','Negative Structural Load Factor')
hold off
n_aero_cruise = (0.5*density_base*(cruiseVelocity_EAS^2)*wingArea*CL_max)/weight;
fprintf('n_aero at intended cruise velocity is: %g\n',n_aero_cruise)
R_pull_up_n_aero = (optimal_velocity_max_range^2)/(9.81*(n_aero_cruise-1));
fprintf('Radius for pull up at n_aero: %g m\n',R_pull_up_n_aero)
R_pull_up_n_struct = (optimal_velocity_max_range^2)/(9.81*(n_positive_struc-1));
fprintf('Radius for pull up at n_struc(+): %g m\n',R_pull_up_n_struct)
R_level_turn_n_aero = (optimal_velocity_max_range^2)/(9.81*(sqrt((n_aero_cruise^2)-1)));
fprintf('Turn radius for level turn at n_aero: %g m\n',R_level_turn_n_aero)
R_level_turn_n_struct = (optimal_velocity_max_range^2)/(9.81*(sqrt((n_positive_struc^2)-1)));
fprintf('Turn radius for level turn at n_struc(+): %g m\n',R_level_turn_n_struct)
%PROJECT PART G UPDATED SCRIPT
thrust_takeoff = 70;
V_LO = 1.2*stall_velocity;
V_TD = 1.2*stall_velocity;
power_takeoff = thrust_takeoff*0.7*V_LO;
CL_roll = 0.37529;
drag_takeoff = 0.5*density_base*((0.7*V_LO)^2)*wingArea*(CD_0_Total+(K*(CL_roll^2)));
lift_takeoff = 0.5*density_base*((0.7*V_LO)^2)*wingArea*CL_roll;
coeff_friction_takeoff = 0.05;
s_g_takeoff = ((V_LO)^2)/(2*9.81*((thrust_takeoff-drag_takeoff-coeff_friction_takeoff*(weight-lift_takeoff))/weight));
fprintf('The ground roll distance for takeoff is: %.3f m\n',s_g_takeoff)
n_aero_pull_up = (0.5*density_base*(V_LO^2)*wingArea*CL_max)/weight;
R_take_off = (V_LO^2)/(9.81*(n_aero_pull_up-1));
a_takeoff = 17;
s_takeoff_tr = R_take_off*sind(17);
fprintf('Takeoff transition distance is: %.3f m\n',s_takeoff_tr)
h_obstacle = 50/3.281;
h_tr = R_take_off - (R_take_off*cosd(17));
h_a = h_obstacle - h_tr;
s_a = h_a/(tand(17));
fprintf('Air distance is: %.3f m\n',s_a)
takeoff_total = s_a + s_takeoff_tr + s_g_takeoff;
fprintf('Total takeoff distance is: %.3f m\n',takeoff_total)
takeoff_ft = takeoff_total*3.281;
fprintf('Total takeoff distance in ft is: %.3f ft\n',takeoff_ft)
thrust_rev = 20;
Power_rev = thrust_rev*0.7*V_TD;
drag_landing = 0.5*density_base*((0.7*V_TD)^2)*wingArea*(CD_0_Total+(K*(CL_roll^2)));
lift_landing = 0.5*density_base*((0.7*V_TD)^2)*wingArea*CL_roll;
coeff_brake = 0.5;
s_g_landing = ((V_TD)^2)/(2*9.81*((thrust_rev+drag_landing+coeff_brake*(weight-lift_landing))/weight));
R_landing = (V_TD^2)/(9.81*(n_aero_pull_up-1));
a_landing = 17;
s_landing_f = R_landing*(sind(a_landing));
h_tr_landing = R_landing - (R_landing*cosd(17));
h_a_landing = h_obstacle - h_tr_landing;
s_a_landing = h_a_landing/(tand(17));
s_landing_total = s_a_landing + s_landing_f + s_g_landing;
s_landing_ft = s_landing_total*3.281;
fprintf('The landing approach distance is: %.3f m\n',s_a_landing)
fprintf('The landing flare distance is: %.3f m\n',s_landing_f)
fprintf('The landing ground roll distance is: %.3f m\n',s_g_landing)
fprintf('The total landing distance is: %.3f m\n',s_landing_total)
fprintf('The total landing distance in ft is: %.3f ft\n',s_landing_ft)
figure;
plot([0 s_g_takeoff],[0 0],'r-','LineWidth',2.5)
s_tr_plot = linspace(s_g_takeoff,s_takeoff_tr+s_g_takeoff,18);
theta1 = linspace(0,17,18);
h_tr_plot1 = R_take_off-R_take_off*cosd(theta1);
hold on
plot(s_tr_plot,h_tr_plot1,'b-','LineWidth',2.5)
plot([s_takeoff_tr+s_g_takeoff takeoff_total],[h_tr 15.24],'g-','LineWidth',2.5)
plot([takeoff_total takeoff_total],[0 15.24],'k-','LineWidth',2.5)
title('Trajectory of the GeoHawk during Takeoff')
legend('Ground Roll','Transition (Pull up)','Climb','Obstacle Height')
xlabel('Take off Distance (in m)')
ylabel('Altitude (in m)')
hold off
figure;
plot([0 s_a_landing],[15.24 h_tr],'g-','LineWidth',2.5)
hold on
s_flare_plot = linspace(s_a_landing,s_a_landing+s_landing_f,18);
theta2 = linspace(17,0,18);
h_tr_plot2 = R_landing - R_landing*cosd(theta2);
plot(s_flare_plot,h_tr_plot2,'b-','LineWidth',2.5)
plot([s_a_landing+s_landing_f s_landing_total],[0 0],'r-','LineWidth',2.5)
plot([0 0],[0 15.24],'k-','LineWidth',2.5)
legend('Approach','Flare','Ground Roll','Obstacle Height')
title('Trajector of GeoHawk during landing')
xlabel('Landing Distance (in m)')
ylabel('Altitude (in m)')
E_takeoff = (thrust_takeoff*takeoff_total)/(motor_efficiency*propeller_efficiency);
E_landing = (thrust_rev*s_g_landing)/(motor_efficiency*propeller_efficiency);
max_range_updated = ((usable_energy-E_takeoff-E_landing)*motor_efficiency*propeller_efficiency*CL_CD_max)/weight;
max_endurance_updated = ((usable_energy-E_takeoff-E_landing)*motor_efficiency*propeller_efficiency*((airDensity*wingArea)^(1/2))*((0.77585^(3/2))/(0.04588)))/((2^(1/2))*weight^(3/2));
fprintf('The maximum range of the GeoHawk after factoring in energy losses due to takeoff and landing is: %.3f m\n',max_range_updated)
fprintf('The max endurance of the GeoHawk after factoring in energy losses due to takeoff and landing is: %.3f s \n',max_endurance_updated)
lift_cruise = 0.5*airDensity*(optimal_velocity_max_range^2)*wingArea*0.77585;
drag_cruise = 0.5*airDensity*(optimal_velocity_max_range^2)*wingArea*(CD_0_Total+(K*(0.77585^2)));
fprintf('The lift generated during cruise is: %.3f \n',lift_cruise)
fprintf('The drag generated during cruise is: %.3f \n',drag_cruise)
V_LO_dens_alt = 1.2*((2*weight)./(density*wingArea*CL_max)).^(1/2);
Power_req =((0.5*density.*(V_LO_dens_alt.^2)*wingArea*CD_0_Total)+((2*K*weight^2)./(density.*(V_LO_dens_alt.^2)*wingArea))).*V_LO_dens_alt;
P_ex = Power_A_dens_alt - Power_req;
R_C = P_ex/weight;
figure;
plot(h,R_C,'r-','LineWidth',2)
xlim([0 78])
i = 1;
while R_C(i) >= 0
i = i+1;
end
j = 1;
while R_C(j) >= (100*0.3048)/60
j = j+1;
end
plot(h(1:i),R_C(1:i),'r','LineWidth',2)
hold on
service_ceiling = h(j)*ones(size(R_C(1:i)));
absolute_ceiling = h(i)*ones(size(R_C(1:i)));
plot(service_ceiling(1:i),R_C_cruise_velocity(1:i),'b','LineWidth',2)
plot(absolute_ceiling(1:i),R_C_cruise_velocity(1:i),'g','LineWidth',2)
fprintf('The service ceiling of the GeoHawk is: %g km\n',h(j)/1000)
fprintf('The absolute ceiling of the GeoHawk is: %g km\n',h(i)/1000)
xlabel('Altitude (in m)','FontSize',18)
ylabel('Rate of Climb at Liftoff Speed','FontSize',18)
title('Rate of Climb Plot at Liftoff Speed','FontSize',18)
xline(76.2,'k','LineWidth',2)
legend('Rate of Climb','Service Ceiling','Absolute Ceiling','Cruise Altitude','FontSize',18)

