% =========================================================================
% TRANSFORMADOR NO LINEAL - Simulacion y post-procesado
% Diseno: 300 W, 220 V / tap 127 V (196 esp), nucleo EI-875, AWG 16, M-36
% =========================================================================
clear; clc; close all;

%% --- Parametros (los del bloque, sin cambios) ---
f  = 60;  w = 2*pi*f;  Ts = 1e-5;
tout = 2;

Np = 340;  Ns = 196;                    % Tap 127 V
R_combined = 1.60;                      % Rp + Rs' (Ohm)
L_combined = 1.7/w;                     % (Xp + Xs')/w = 4.51e-3 H
Rm = 58313;                             % Ohm
Lm_unsat = 1429/w;                      % 3.791 H
Lm_sat   = 0.05*Lm_unsat;               % 0.19 H
lambda_sat = Np*1.5*2.43e-3;            % 1.239 Wb

V_nom = 220;  A_nom = sqrt(2)*V_nom;    % fuente en pico
R_load = 127^2/300;                     % 53.76 Ohm (carga nominal en tap 127 V)

mdl = 'transformador_nolineal';         % nombre de tu modelo .slx

%% --- Caso 1: carga nominal ---
out = sim(mdl, 'StopTime', num2str(tout));
vp = out.vp;  ip = out.ip;  vs = out.vs;  is_ = out.is;  % is es palabra cargada, uso is_

t = vp.Time;
% Regimen permanente: descartar el primer 60% (transitorio de energizacion)
idx = t > 0.6*tout;

% --- Metricas RMS y potencias ---
Vp_rms = rms(vp.Data(idx));
Ip_rms = rms(ip.Data(idx));
Vs_rms = rms(vs.Data(idx));
Is_rms = rms(is_.Data(idx));
Pp = mean(vp.Data(idx).*ip.Data(idx));      % Potencia activa primario (W)
Ps = mean(vs.Data(idx).*is_.Data(idx));     % Potencia activa carga (W)
Sp = Vp_rms*Ip_rms;                          % Aparente primario (VA)
FP = Pp/Sp;                                  % Factor de potencia
eta = Ps/Pp;                                 % Eficiencia
reg = (127 - Vs_rms)/Vs_rms*100;             % Regulacion (%) vs vacio nominal

fprintf('--- Carga nominal (%.0f Ohm) ---\n', R_load);
fprintf('Vp=%.1f V  Ip=%.3f A  Vs=%.1f V  Is=%.3f A\n', Vp_rms, Ip_rms, Vs_rms, Is_rms);
fprintf('Pp=%.1f W  Ps=%.1f W  FP=%.3f  Eficiencia=%.1f%%  Reg=%.2f%%\n', ...
        Pp, Ps, FP, eta*100, reg);

%% --- Figura 1: formas de onda en regimen permanente (ultimos 3 ciclos) ---
idx3 = t > tout - 3/f;
figure('Name','Formas de onda');
subplot(2,1,1);
plot(t(idx3)*1000, vp.Data(idx3), t(idx3)*1000, vs.Data(idx3));
grid on; xlabel('Tiempo (ms)'); ylabel('Tension (V)');
legend('v_p','v_s'); title('Tensiones primario y secundario');
subplot(2,1,2);
plot(t(idx3)*1000, ip.Data(idx3), t(idx3)*1000, is_.Data(idx3));
grid on; xlabel('Tiempo (ms)'); ylabel('Corriente (A)');
legend('i_p','i_s'); title('Corrientes');

%% --- Caso 2: ensayo de vacio (magnetizacion) ---
R_load_backup = R_load;
R_load = 1e6;                            % secundario efectivamente abierto
out0 = sim(mdl, 'StopTime', num2str(tout));
ip0 = out0.ip;  t0 = ip0.Time;
idx0 = t0 > 0.6*tout;
I0_rms = rms(ip0.Data(idx0));
P0 = mean(out0.vp.Data(idx0).*ip0.Data(idx0));
fprintf('\n--- Ensayo de vacio ---\n');
fprintf('I0=%.4f A (teorico ~0.155 A)  P0=%.3f W (teorico ~0.83 W)\n', I0_rms, P0);

%% --- Caso 3: sobreexcitacion (saturacion visible) ---
R_load = 1e6;
A_nom_backup = A_nom;
A_nom = sqrt(2)*290;                     % 290 V RMS -> B ~1.32 T
outS = sim(mdl, 'StopTime', num2str(tout));
A_nom = A_nom_backup;  R_load = R_load_backup;

%% --- Figura 2: corriente de magnetizacion nominal vs sobreexcitada ---
figure('Name','Saturacion');
i0n = ip0;  i0s = outS.ip;
idxn = i0n.Time > tout - 2/f;  idxs = i0s.Time > tout - 2/f;
plot(i0n.Time(idxn)*1000, i0n.Data(idxn), 'LineWidth', 1.2); hold on;
plot(i0s.Time(idxs)*1000, i0s.Data(idxs), 'LineWidth', 1.2);
grid on; xlabel('Tiempo (ms)'); ylabel('Corriente de magnetizacion (A)');
legend('220 V (B \approx 1.0 T)', '290 V (B \approx 1.32 T)');
title('Efecto de la saturacion en la corriente de vacio');