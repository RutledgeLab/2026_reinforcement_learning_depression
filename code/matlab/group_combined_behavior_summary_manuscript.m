function group_combined_behavior_summary_manuscript()

%%%%% list_version %%%%%
% version_data, list_block, list_prob, list_outcome, nSurvey_max
list_version = {
    'depression_denseSampling_remote',      [1:7], [0.75, 0.25], [30,10], 2;
    'community_remote',                     [1:6], [0.75, 0.25], [30,10], 3;
    'depression_monthly_remote',            [1:5], [0.75, 0.25], [30,10], 5;

    % 'depression_denseSampling_practice',    [1],   [0.75, 0.25], [30,10], 0;
    % 'community_practice',                   [1],   [0.75, 0.25], [30,10], 0;
    % 'depression_denseSampling_practice',    [1],   [0.75, 0.25], [30,10], 0;
    };
nVersion = size(list_version,1);

% directory
dirEFA = fullfile('survey_efa');
dirPCA = fullfile('survey_pca');
dirSurvey = fullfile('survey_item');
mkdir(dirSurvey);

dirFig = fullfile('../../figures/manuscript');
mkdir(dirFig);

% list_outcome
list_outcome = [1, 0];
nOutcome = numel(list_outcome);

% list_stim
list_stim = [1, 2];
nStim = numel(list_stim);

% list_model_learning
list_model_learning = {
    'hbi_RL_outcomeSmall_initSmall_distSmall_combined'; % main: varied small rewards
    'hbi_RL_outcomeSmall_initSmall_blockdistSmall'; % main: varied small rewards

    % 'hbi_RL_outcomeSmall_initSmall_senLarge_combined'; % SM: varied large rewards
    % 'hbi_RL_outcomeSmall_initSmall_blocksenLarge'; % SM: varied large rewards

    'hbi_RL_outcomeSmall_initSmall_blockparam';

    };
nModel_learning = numel(list_model_learning);


% list_model_happiness
list_model_happiness = {
    'hbi_happy_p_ppe_hbiRL_distSmall_combined'; % pre-fit distSmall RL model on behavior
    };
nModel_happiness = numel(list_model_happiness);


% factor scores
list_method = {'efa','pca'};
% list_method = {'efa'};
nMethod = numel(list_method);

% list_rotation = {'none', 'oblimin'};
list_rotation = {'none', 'oblimin', 'varimax'};
nRotation = numel(list_rotation);

refData_factor = 'refMatch'; % PCA on MDD and controls together
% refData_factor = 'refMDD'; % PCA on MDD only

% nFactor = 2;
nFactor = 3;


clear allData
for v = 1:nVersion

    % version_data
    version_data = list_version{v,1};

    list_block = list_version{v,2};
    list_prob = list_version{v,3};
    win_loss = list_version{v,4};
    nSurvey_max = list_version{v,5};

    nBlock = numel(list_block);


    allData{v}.version_data = version_data;
    allData{v}.list_block = list_block;
    allData{v}.win_loss = win_loss;
    allData{v}.list_prob = list_prob;

    % sublist
    sublist = textread(sprintf('sublist_%s', version_data), '%s');
    nSub = numel(sublist);
    allData{v}.sublist = sublist;

    % directory
    dirData = fullfile('../../data/organizedData', version_data);

    % demo
    switch version_data
        case {'depression_monthly_remote'}
            dirData_demo = fullfile('../../data/organizedData', 'depression_denseSampling_remote');
    end

    %%%%%%%%%%%%%%%%%%%%
    %%%%% analysis %%%%%
    %%%%%%%%%%%%%%%%%%%%
    for s = 1:nSub

        % subname
        subname = sublist{s};

        % load demo
        switch version_data
            case {'depression_monthly_remote'}
                filename = sprintf('%s_subjectData_%s.mat', 'depression_denseSampling_remote', subname);
                filename = fullfile(dirData_demo, filename);
                load(filename);
                clear subjectData_demo
                subjectData_demo = subjectData;
        end

        % load data
        filename = sprintf('%s_subjectData_%s.mat', version_data, subname);
        filename = fullfile(dirData, filename);
        load(filename);

        % subID
        allData{v}.subID{s,1} = subjectData.info.subID;

        % timestamp
        allData{v}.timestamp{s,:} = subjectData.info.phq_timestamp_minmax;

        %%%%%%%%%%%%%%%%%%%%%%%
        %%%%% task: fruit %%%%%
        %%%%%%%%%%%%%%%%%%%%%%%
        for b = 1:nBlock

            current_task_data = subjectData.task{b};

            % organize data
            choice = current_task_data.choice;
            outcome = current_task_data.outcome;

            nTrial_block = numel(choice);

            allData{v}.behavior.choice(s,:,b) = choice;
            allData{v}.behavior.outcome(s,:,b) = outcome;



            %%%%% happiness %%%%%
            happiness_raw = current_task_data.happiness;
            happiness_raw = happiness_raw*100;
            allData{v}.behavior.happiness(s,:,b) = happiness_raw;

            allData{v}.behavior.happiness_mean(s,b) = nanmean(happiness_raw);
            allData{v}.behavior.happiness_sd(s,b) = nanstd(happiness_raw);

            if all(isnan(happiness_raw))
                allData{v}.behavior.happiness_backfilled(s,:,b) = NaN(1,nTrial_block);
                allData{v}.behavior.happiness_interp(s,:,b) = NaN(1,nTrial_block);
            else
                allData{v}.behavior.happiness_backfilled(s,:,b) = fillmissing(happiness_raw,'next');
                ratingno = find(~isnan(happiness_raw));
                allData{v}.behavior.happiness_interp(s,:,b) = interp1(ratingno, happiness_raw(ratingno), [1:nTrial_block]);
            end

            %%%%% p(good) %%%%%
            choice_notnan = choice(~isnan(choice));
            if isempty(choice_notnan)
                pGood = NaN;
            else
                isGood = double(choice_notnan==1);
                pGood = mean(isGood);
            end
            allData{v}.behavior.choice_pGood_average(s,b) = pGood;


            %%%%% p(stay) %%%%%
            choice_notnan = choice(~isnan(choice));
            if isempty(choice_notnan)
                pStay = NaN;
            else
                isStay = double(choice_notnan(2:end)==choice_notnan(1:end-1));
                pStay = mean(isStay);
            end
            allData{v}.behavior.choice_pStay_average(s,b) = pStay;

            %%%%% p(good) trajectory %%%%%
            if any(isnan(choice))
                isGood = NaN(nTrial_block,1);
            else
                isGood = double(choice==1);
            end
            p_good_smooth = smooth(isGood, 5);
            allData{v}.behavior.choice_isGood(s,:,b) = isGood;
            allData{v}.behavior.choice_pGood_smooth(s,:,b) = p_good_smooth;

            %%%%% p(stay) trajectory %%%%%
            if any(isnan(choice))
                isStay = NaN(nTrial_block,1);
                p_stay_smooth = NaN(nTrial_block,1);
            else
                isStay = double(choice(2:end)==choice(1:end-1));
                p_stay_smooth = smooth(isStay, 5);
                p_stay_smooth = [p_stay_smooth; NaN];
                isStay = [isStay; NaN];
            end
            allData{v}.behavior.choice_isStay(s,:,b) = isStay;
            allData{v}.behavior.choice_pStay_smooth(s,:,b) = p_stay_smooth;

            %%%%% p(stay)/happiness: win vs loss %%%%%
            idx = 0;
            for i = 1:nOutcome

                idx = idx + 1;
                idx_select = (outcome==list_outcome(i));
                trialno_select = find(idx_select);
                trialno_select(trialno_select>=nTrial_block) = [];
                trialno_select_next = trialno_select + 1;

                isStay = choice(trialno_select_next)==choice(trialno_select);
                pStay = mean(isStay);

                allData{v}.behavior.choice_pStay_outcome(s,idx,b) = pStay;
                allData{v}.behavior.happiness_outcome(s,idx,b) = nanmean(happiness_raw(trialno_select));

            end

            %%%%% p(stay)/happiness: good vs bad %%%%%
            idx = 0;
            for j = 1:nStim

                idx = idx + 1;
                idx_select = (choice==list_stim(j));
                trialno_select = find(idx_select);
                trialno_select(trialno_select>=nTrial_block) = [];
                trialno_select_next = trialno_select + 1;

                isStay = choice(trialno_select_next)==choice(trialno_select);
                pStay = mean(isStay);

                allData{v}.behavior.choice_pStay_stim(s,idx,b) = pStay;

            end

            %%%%% p(stay)/happiness: good/bad X win/loss %%%%%
            idx = 0;
            for j = 1:nStim
                for i = 1:nOutcome

                    idx = idx + 1;

                    idx_select = (choice==list_stim(j)) & (outcome==list_outcome(i));
                    trialno_select = find(idx_select);
                    trialno_select(trialno_select>=nTrial_block) = [];
                    trialno_select_next = trialno_select + 1;

                    isStay = choice(trialno_select_next)==choice(trialno_select);
                    pStay = mean(isStay);

                    allData{v}.behavior.choice_pStay_stim_outcome(s,idx,b) = pStay;

                end
            end

        end % end of block

        %%%%% life satisfactation %%%%%
        switch version_data
            case {'depression_monthly_remote'}
                allData{v}.questionnaire.life_satisfaction(s,1) = subjectData_demo.demographics.life;
            otherwise
                allData{v}.questionnaire.life_satisfaction(s,1) = subjectData.demographics.life;

        end

        %%%%% questionnaire %%%%%
        for i = 1:nSurvey_max

            allData{v}.questionnaire.PHQ_total(s,i) = subjectData.questionnaire.PHQ{i}.score_total;
            allData{v}.questionnaire.GAD_total(s,i) = subjectData.questionnaire.GAD{i}.score_total;
            allData{v}.questionnaire.MASQ_anhedonic_depression(s,i) = subjectData.questionnaire.MASQ{i}.score_anhedonic_depression;
            allData{v}.questionnaire.AMI_behavioral(s,i) = subjectData.questionnaire.AMI{i}.score_behavioral;

            allData{v}.questionnaire.PHQ_item(s,:,i) = subjectData.questionnaire.PHQ{i}.score_item;
            allData{v}.questionnaire.GAD_item(s,:,i) = subjectData.questionnaire.GAD{i}.score_item;
            allData{v}.questionnaire.MASQ_anhedonic_depression_item(s,:,i) = subjectData.questionnaire.MASQ{i}.score_anhedonic_depression_item;
            allData{v}.questionnaire.AMI_behavioral_item(s,:,i) = subjectData.questionnaire.AMI{i}.score_behavioral_item;

            allData{v}.questionnaire.PHQ_distress(s,i) = subjectData.questionnaire.PHQ{i}.score_distress;
            allData{v}.questionnaire.GAD_distress(s,i) = subjectData.questionnaire.GAD{i}.score_distress;

        end

        %%%%% demographics %%%%%
        switch version_data
            case {'depression_monthly_remote'}
                allData{v}.demographics.age(s,1) = subjectData_demo.demographics.age;
                allData{v}.demographics.gender(s,1) = subjectData_demo.demographics.gender_code;
                allData{v}.demographics.education(s,1) = subjectData_demo.demographics.education_year;
            otherwise
                allData{v}.demographics.age(s,1) = subjectData.demographics.age;
                allData{v}.demographics.gender(s,1) = subjectData.demographics.gender_code;
                allData{v}.demographics.education(s,1) = subjectData.demographics.education_year;
        end

        %%%%% diagnosis: PHQ %%%%
        %  if 5 or more of the 9 depressive symptom criteria have been
        % present at least “more than half the days” [score 2] in the past 2 weeks,
        % and 1 of the symptoms is depressed mood or anhedonia.

        for i = 1:nSurvey_max

            phq_item = allData{v}.questionnaire.PHQ_item(s,:,i);
            diagnosis_phq = NaN;
            if ~isnan(sum(phq_item))
                diagnosis_phq = ((phq_item(1)>=2) | (phq_item(2)>=2)) & (sum(phq_item>=2)>=5);
            end
            allData{v}.demographics.diagnosis_phq(s,i) = double(diagnosis_phq);

        end

        %  if 5 or more of the 9 depressive symptom criteria have been
        % present at least “Several days” [score 1] in the past 2 weeks,
        % and either depressed mood or anhedonia has been present at least
        % "More than half the days" [score 2] in the past 2 weeks.

        for i = 1:nSurvey_max

            phq_item = allData{v}.questionnaire.PHQ_item(s,:,i);
            diagnosis_phq = NaN;
            if ~isnan(sum(phq_item))
                diagnosis_phq = ((phq_item(1)>=2) | (phq_item(2)>=2)) & (sum(phq_item>=1)>=5);
            end
            allData{v}.demographics.diagnosis_phq_lowcutoff(s,i) = double(diagnosis_phq);

        end

        %%%%% phq: redcap %%%%%
        if v==1

            % prescreen
            phq_item = subjectData.phq8_redcap.prescreen;
            allData{v}.phq8_redcap.prescreen_item(s,:) = phq_item;
            allData{v}.phq8_redcap.prescreen_total(s,:) = sum(phq_item);

            diagnosis_phq = NaN;
            if ~isnan(sum(phq_item))
                diagnosis_phq = ((phq_item(1)>=2) | (phq_item(2)>=2)) & (sum(phq_item>=2)>=5);
            end
            allData{v}.demographics.diagnosis_phq_prescreen(s,1) = double(diagnosis_phq);

            % prescreen: lowcutoff
            phq_item = subjectData.phq8_redcap.prescreen;
            allData{v}.phq8_redcap.prescreen_item(s,:) = phq_item;
            allData{v}.phq8_redcap.prescreen_total(s,:) = sum(phq_item);

            diagnosis_phq = NaN;
            if ~isnan(sum(phq_item))
                diagnosis_phq = ((phq_item(1)>=2) | (phq_item(2)>=2)) & (sum(phq_item>=1)>=5);
            end
            allData{v}.demographics.diagnosis_phq_lowcutoff_prescreen(s,1) = double(diagnosis_phq);



            % scid
            phq_item = subjectData.phq8_redcap.scid;
            allData{v}.phq8_redcap.scid_item(s,:) = phq_item;
            allData{v}.phq8_redcap.scid_total(s,:) = sum(phq_item);

            diagnosis_phq = NaN;
            if ~isnan(sum(phq_item))
                diagnosis_phq = ((phq_item(1)>=2) | (phq_item(2)>=2)) & (sum(phq_item>=2)>=5);
            end
            allData{v}.demographics.diagnosis_phq_scid(s,1) = double(diagnosis_phq);

            % scid: lowcutoff
            phq_item = subjectData.phq8_redcap.scid;
            allData{v}.phq8_redcap.scid_item(s,:) = phq_item;
            allData{v}.phq8_redcap.scid_total(s,:) = sum(phq_item);

            diagnosis_phq = NaN;
            if ~isnan(sum(phq_item))
                diagnosis_phq = ((phq_item(1)>=2) | (phq_item(2)>=2)) & (sum(phq_item>=1)>=5);
            end
            allData{v}.demographics.diagnosis_phq_lowcutoff_scid(s,1) = double(diagnosis_phq);

        end

        %%%%% app_life %%%%%
        if v==1

            allData{v}.app_life.med_ssri(s,1) = subjectData.app_life.med_ssri;
            allData{v}.app_life.med_snri(s,1) = subjectData.app_life.med_snri;
            allData{v}.app_life.med_ndri(s,1) = subjectData.app_life.med_ndri;
            allData{v}.app_life.smoke_100(s,1) = subjectData.app_life.smoke_100;
            allData{v}.app_life.smoke_current(s,1) = subjectData.app_life.smoke_current;

        else

            allData{v}.app_life.med_ssri(s,1) = NaN;
            allData{v}.app_life.med_snri(s,1) = NaN;
            allData{v}.app_life.med_ndri(s,1) = NaN;
            allData{v}.app_life.smoke_100(s,1) = NaN;
            allData{v}.app_life.smoke_current(s,1) = NaN;

        end

        %%%%% timegap %%%%%
        allData{v}.messageTime(s,1) = NaT;
        allData{v}.messageCheck(s,1) = NaN;
        allData{v}.task_timegap(s,:) = NaN(1,nBlock);
        if v==1

            % message check
            allData{v}.messageCheck(s,1) = subjectData.info.messageCheck;

            % message time
            messageTime = subjectData.info.messageTime;
            allData{v}.messageTime(s,1) = messageTime;
            for b = 1:nBlock

                task_timestamp = subjectData.task{b}.timestamp;
                timegap = timeofday(task_timestamp) - timeofday(messageTime);
                allData{v}.task_timegap(s,b) = minutes(timegap); % convert to minutes
            end
        end


    end % end of subject

end % end of version


%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% factor scores %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%
% for v = 1:nVersion
for v = 1:3

    % version_data
    version_data = list_version{v,1};

    nSurvey_max = list_version{v,5};

    % sublist
    sublist = allData{v}.sublist;
    nSub = numel(sublist);


    for idx_method = 1:nMethod

        % method_name
        method_name = list_method{idx_method};

        for idx_rotation = 1:nRotation

            % rotation_type
            rotation_type = list_rotation{idx_rotation};

            % read factor scores
            filename = sprintf('%s_%s_%s_%dfactor_all_%s_score.csv', refData_factor, method_name, rotation_type, nFactor, version_data);
            switch method_name
                case {'efa'}
                    filename = fullfile(dirEFA, filename);
                case {'pca'}
                    filename = fullfile(dirPCA, filename);
            end
            T_factor = readtable(filename);

            %%%%% merge to data %%%%%
            for s = 1:nSub

                % subname
                subname = sublist{s};

                for i = 1:nSurvey_max

                    idx_select = (T_factor.subID==str2num(subname) & T_factor.time==i);

                    switch rotation_type
                        case {'none', 'oblimin', 'varimax'}
                            allData{v}.factor_score.(method_name).(rotation_type)(s,1,i) = T_factor.F1(idx_select);
                            allData{v}.factor_score.(method_name).(rotation_type)(s,2,i) = T_factor.F2(idx_select);

                            if nFactor==3
                                allData{v}.factor_score.(method_name).(rotation_type)(s,3,i) = T_factor.F3(idx_select);
                            end

                    end

                end

            end % end of subject


        end % end of rotation

    end % end of method


end % end of version






%%%%%%%%%%%%%%%%%
%%%%% model %%%%%
%%%%%%%%%%%%%%%%%
%%%%% learning %%%%%
% for v = 1:nVersion
for v = 1:3

    % version_data
    version_data = list_version{v,1};
    list_block = list_version{v,2};

    nBlock = numel(list_block);

    blockname = sprintf('block_%d-%d', min(list_block), max(list_block));

    % sublist
    sublist = textread(sprintf('sublist_%s', version_data), '%s');
    nSub = numel(sublist);

    for m = 1:nModel_learning

        % load model
        model_name = sprintf('%s_%s', list_model_learning{m}, blockname);
        dirModel_learning = fullfile('../../data/modelData', version_data, 'learning', model_name);

        %%%%% hbi %%%%%
        % load model
        filename = sprintf('mle_%s_group.mat', model_name);
        filename = fullfile(dirModel_learning, filename);
        load(filename); % cbm

        % model info
        allData{v}.model_learning{m}.model_name = model_name;
        allData{v}.model_learning{m}.parameter_name = cbm.model_info.nameParameter;
        allData{v}.model_learning{m}.parameter = cbm.model_info.subject.parameter;
        allData{v}.model_learning{m}.pseudo_r2 = cbm.model_info.subject.pseudo_r2;

        nParam = cbm.model_info.nFree;
        nTrial = cbm.model_info.nTrial_per_subject;
        LL_model = cbm.model_info.subject.LL_model;

        allData{v}.model_learning{m}.aic = 2*nParam - 2*LL_model;
        allData{v}.model_learning{m}.bic = nParam*log(nTrial) - 2*LL_model;

        allData{v}.model_learning{m}.model_var = cbm.model_info.subject.model_var;

        % model prediction
        for s = 1:nSub
            for b = 1:nBlock

                choice_pGood = cbm.model_info.subject.model_var{s}{b}.trial_p_choice(:,1);

                % if no data
                if sum(cbm.model_info.subject.model_var{s}{b}.trial_subject_choice(:))==0
                    choice_pGood = NaN(size(choice_pGood));
                end

                allData{v}.model_learning{m}.choice_pGood(s,:,b) = choice_pGood;

            end % end of block
        end % end of subject

    end % end of model

end


%%%%% happiness %%%%%
happiness_type = 'raw';
% for v = 1:nVersion
for v = 1:3

    % version_data
    version_data = list_version{v,1};
    list_block = list_version{v,2};

    nBlock = numel(list_block);

    blockname = sprintf('block_%d-%d', min(list_block), max(list_block));

    % sublist
    sublist = textread(sprintf('sublist_%s', version_data), '%s');
    nSub = numel(sublist);

    for m = 1:nModel_happiness

        % model_name
        model_name = sprintf('%s_%s', list_model_happiness{m}, blockname);

        % dirModel
        dirModel_happiness = fullfile('../../data/modelData', version_data, 'happiness', happiness_type, model_name);

        %%%%% hbi %%%%%
        % load model
        filename = sprintf('mle_%s_%s_group.mat', happiness_type, model_name);
        filename = fullfile(dirModel_happiness, filename);
        load(filename); % cbm

        % model info
        allData{v}.model_happiness_raw{m}.model_name = model_name;
        allData{v}.model_happiness_raw{m}.parameter_name = cbm.model_info.nameParameter;
        allData{v}.model_happiness_raw{m}.parameter = cbm.model_info.subject.parameter;
        allData{v}.model_happiness_raw{m}.r2 = cbm.model_info.subject.r2;

        nParam = cbm.model_info.nFree;

        for s = 1:nSub

            % subname
            subname = sublist{s};

            sd_residual = cbm.model_info.subject.parameter(s,end);

            LL_model = cbm.model_info.subject.LL_model(s);

            % constant model
            model_var = cbm.model_info.subject.model_var{s};
            nBlock = numel(model_var);
            subject_happiness_data = [];
            for b = 1:nBlock
                rating_happiness_data = model_var{b}.rating_happiness_data;
                if all(~isnan(rating_happiness_data))
                    subject_happiness_data = [subject_happiness_data; rating_happiness_data];
                end
            end
            nTrial_fitting = numel(subject_happiness_data);
            subject_happiness_residual = subject_happiness_data - mean(subject_happiness_data);
            LL_null = sum(log(normpdf(subject_happiness_residual, 0, sd_residual)));

            pseudo_r2 = 1 - LL_model/LL_null;
            allData{v}.model_happiness_raw{m}.pseudo_r2(s,1) = pseudo_r2;

            % allData{v}.model_happiness_raw{m}.aic(s,1) = 2*nParam + nTrial*log(mse_model);
            % allData{v}.model_happiness_raw{m}.bic(s,1) = nParam*log(nTrial) + nTrial*log(mse_model);

            allData{v}.model_happiness_raw{m}.aic = 2*nParam - 2*LL_model;
            allData{v}.model_happiness_raw{m}.bic = nParam*log(nTrial_fitting) - 2*LL_model;


            for b = 1:nBlock

                trial_happiness_pred = cbm.model_info.subject.model_var{s}{b}.trial_happiness_pred;
                allData{v}.model_happiness_raw{m}.trial_happiness_pred(s,:,b) = trial_happiness_pred;

                trial_happiness_data = cbm.model_info.subject.model_var{s}{b}.trial_happiness_data;
                allData{v}.model_happiness_raw{m}.trial_happiness_data(s,:,b) = trial_happiness_data;

                trial_happiness_residual = NaN(size(trial_happiness_data));
                rating_trialno = find(~isnan(trial_happiness_data));
                rating_happiness_residual = cbm.model_info.subject.model_var{s}{b}.rating_happiness_residual;
                trial_happiness_residual(rating_trialno) = rating_happiness_residual;

                allData{v}.model_happiness_raw{m}.trial_happiness_residual(s,:,b) = trial_happiness_residual;
                allData{v}.model_happiness_raw{m}.happiness_residual_sd(s,b) = nanstd(rating_happiness_residual);
                allData{v}.model_happiness_raw{m}.happiness_pred_sd(s,b) = nanstd(trial_happiness_pred(rating_trialno));

            end % end of block


        end % end of subject
    end % end of model

end


%%%%% redcap info %%%%%
for v = 1:2

    % version_data
    version_data = list_version{v,1};

    % load data
    filename = sprintf('subject_medication_%s.csv', version_data);

    T_redcapInfo = readtable(filename);

    % organize data
    sublist = allData{v}.sublist;
    nSub = numel(sublist);
    for s = 1:nSub

        % idx_subject
        subno = str2num(sublist{s});

        % current_data
        idx_subject = (T_redcapInfo.redcapID==subno);
        current_data = T_redcapInfo(idx_subject,:);

        %%%%% antidepressant %%%%%
        answer = NaN;
        if v==1

            isAntidepressant = current_data.prescreen_med_antidepressant{:};
            if ~isempty(isAntidepressant)
                switch isAntidepressant
                    case {'Yes'}
                        answer = 1;
                    case {'No'}
                        answer = 0;
                end
            end

        elseif v==2

            isPsychoactive = current_data.prescreen_med_psychoactive{:};
            notAntidepressant = current_data.prescreen_med_not_antidepressant{:};
            if ~isempty(isPsychoactive)
                switch isPsychoactive
                    case {'Yes'}
                        switch notAntidepressant
                            case {'Yes'}
                                answer = 0;
                            case {'No'}
                                answer = 1;
                        end
                    case {'No'}
                        answer = 0;
                end
            end

        end
        allData{v}.redcap_info.antidepressant(s,1) = answer;

        %%%%% antianxiety %%%%%
        answer = NaN;
        if v==1

            isAntianxiety = current_data.prescreen_med_antianxiety{:};
            if ~isempty(isAntianxiety)
                switch isAntianxiety
                    case {'Yes'}
                        answer = 1;
                    case {'No'}
                        answer = 0;
                end
            end

        elseif v==2

            answer = NaN;

        end
        allData{v}.redcap_info.antianxiety(s,1) = answer;



        %%%%% smoking %%%%%
        answer = NaN;
        if v==1

            isSmoke = current_data.prescreen_nicotine_use{:};
            if ~isempty(isSmoke)
                switch isSmoke
                    case {'Yes'}
                        answer = 1;
                    case {'No'}
                        answer = 0;
                end
            end

        elseif v==2

            answer = NaN;

        end
        allData{v}.redcap_info.smoke_history(s,1) = answer;

        %%%%% drink/drug %%%%%
        answer = NaN;
        isSubstance = current_data.prescreen_substance_use{:};
        if ~isempty(isSubstance)
            switch isSubstance
                case {'Yes'}
                    answer = 1;
                case {'No'}
                    answer = 0;
            end
        end
        allData{v}.redcap_info.substance_history(s,1) = answer;

    end

end



%%%%% scid info %%%%%
filename = 'scid_matrix_20261119.csv';


data_scid = readtable(filename);

idx_ver = 1;
sublist = allData{idx_ver}.sublist;
nSub = numel(sublist);

allData{idx_ver}.scid.completed = NaN(nSub,1);

allData{idx_ver}.scid.mde_current = NaN(nSub,1);
allData{idx_ver}.scid.mde_past = NaN(nSub,1);

allData{idx_ver}.scid.isRecurrent = NaN(nSub,1);

allData{idx_ver}.scid.mdd_lifetime = NaN(nSub,1);
allData{idx_ver}.scid.mdd_current = NaN(nSub,1);
allData{idx_ver}.scid.mdd_remitted = NaN(nSub,1);

allData{idx_ver}.scid.manic_current = NaN(nSub,1);
allData{idx_ver}.scid.manic_past = NaN(nSub,1);
allData{idx_ver}.scid.hypomanic_current = NaN(nSub,1);
allData{idx_ver}.scid.hypomanic_past = NaN(nSub,1);

allData{idx_ver}.scid.pdd = NaN(nSub,1);

allData{idx_ver}.scid.bipolar_1 = NaN(nSub,1);
allData{idx_ver}.scid.bipolar_2 = NaN(nSub,1);

allData{idx_ver}.scid.alcohol_use_disorder = NaN(nSub,1);
allData{idx_ver}.scid.substance_use_disorder = NaN(nSub,1);

allData{idx_ver}.scid.panic_disorder_past = NaN(nSub,1);
allData{idx_ver}.scid.panic_disorder_current = NaN(nSub,1);
allData{idx_ver}.scid.gad = NaN(nSub,1);
allData{idx_ver}.scid.agoraphobia = NaN(nSub,1);
allData{idx_ver}.scid.social_anxiety_disorder = NaN(nSub,1);

allData{idx_ver}.scid.ocd = NaN(nSub,1);

allData{idx_ver}.scid.ptsd_past = NaN(nSub,1);
allData{idx_ver}.scid.ptsd_current = NaN(nSub,1);

allData{idx_ver}.scid.adhd = NaN(nSub,1);

for s = 1:nSub

    idx_sub = data_scid.record_id==str2num(sublist{s});
    if sum(idx_sub)==0
        allData{idx_ver}.scid.completed(s,1) = 0;
        continue
    else
        allData{idx_ver}.scid.completed(s,1) = 1;
    end

    % mde_current
    mde_current = data_scid.mde_current(idx_sub);
    % if isnan(mde_current)
    %     mde_current = 0;
    % end
    allData{idx_ver}.scid.mde_current(s,1) = mde_current;

    % mde_past
    mde_past = data_scid.mde_past(idx_sub);
    % if isnan(mde_past)
    %     mde_past = 0;
    % end
    allData{idx_ver}.scid.mde_past(s,1) = mde_past;


    % mde, isRecurrent
    mde_single_or_recurrent = data_scid.mde_single_or_recurrent(idx_sub);
    if isnan(mde_single_or_recurrent)
        isRecurrent = NaN;
    else
        switch mde_single_or_recurrent
            case {2}
                isRecurrent = 1;
            case {1}
                isRecurrent = 0;
        end
    end
    allData{idx_ver}.scid.isRecurrent(s,1) = isRecurrent;

    % manic_current
    manic_current = data_scid.manic_current(idx_sub);
    % if isnan(manic_current)
    %     manic_current = 0;
    % end
    allData{idx_ver}.scid.manic_current(s,1) = manic_current;

    % manic_past
    manic_past = data_scid.manic_past(idx_sub);
    % if isnan(manic_past)
    %     manic_past = 0;
    % end
    allData{idx_ver}.scid.manic_past(s,1) = manic_past;

    % hypomanic_current
    hypomanic_current = data_scid.hypomanic_current(idx_sub);
    % if isnan(hypomanic_current)
    %     hypomanic_current = 0;
    % end
    allData{idx_ver}.scid.hypomanic_current(s,1) = hypomanic_current;

    % hypomanic_past
    hypomanic_past = data_scid.hypomanic_past(idx_sub);
    % if isnan(hypomanic_past)
    %     hypomanic_past = 0;
    % end
    allData{idx_ver}.scid.hypomanic_past(s,1) = hypomanic_past;




    % mdd_lifetime
    allData{idx_ver}.scid.mdd_lifetime(s,1) = data_scid.mdd_lifetime(idx_sub);

    % mdd_current
    allData{idx_ver}.scid.mdd_current(s,1) = data_scid.mdd_current(idx_sub);

    % mdd_remitted
    allData{idx_ver}.scid.mdd_remitted(s,1) = data_scid.mdd_in_remission(idx_sub);

    % pdd
    allData{idx_ver}.scid.pdd(s,1) = data_scid.pdd_current(idx_sub);

    % bipolar_1
    allData{idx_ver}.scid.bipolar_1(s,1) = data_scid.bipolar_1(idx_sub);

    % bipolar_2
    allData{idx_ver}.scid.bipolar_2(s,1) = data_scid.bipolar_2(idx_sub);

    % alcohol_use_disorder
    allData{idx_ver}.scid.alcohol_use_disorder(s,1) = data_scid.alcohol_use_disorder(idx_sub);

    % substance_use_disorder
    allData{idx_ver}.scid.substance_use_disorder(s,1) = data_scid.substance_use_disorder(idx_sub);

    % panic_disorder_past
    allData{idx_ver}.scid.panic_disorder_past(s,1) = data_scid.panic_disorder_past(idx_sub);

    % panic_disorder_current
    allData{idx_ver}.scid.panic_disorder_current(s,1) = data_scid.panic_disorder_current(idx_sub);

    % gad
    allData{idx_ver}.scid.gad(s,1) = data_scid.gad(idx_sub);

    % agoraphobia
    allData{idx_ver}.scid.agoraphobia(s,1) = data_scid.agoraphobia(idx_sub);

    % social_anxiety_disorder
    allData{idx_ver}.scid.social_anxiety_disorder(s,1) = data_scid.social_anxiety_disorder(idx_sub);

    % ocd
    allData{idx_ver}.scid.ocd(s,1) = data_scid.ocd(idx_sub);

    % ptsd_past
    allData{idx_ver}.scid.ptsd_past(s,1) = data_scid.ptsd_past(idx_sub);

    % ptsd_current
    allData{idx_ver}.scid.ptsd_current(s,1) = data_scid.ptsd_current(idx_sub);

    % adhd
    allData{idx_ver}.scid.adhd(s,1) = data_scid.adhd(idx_sub);

end


%% matching smaple between MDD an controls
v = 1;
clear sample_patients
for i = 1:numel(allData{v}.sublist)
    sample_patients(i).age = allData{v}.demographics.age(i);
    sample_patients(i).gender = allData{v}.demographics.gender(i);
    sample_patients(i).education = allData{v}.demographics.education(i);
    sample_patients(i).ex = 0;
    sample_patients(i).subject_idx = i;
end

%%%%% target: current or past mdd %%%%%
% MDE
idx_scid = (allData{1}.scid.mde_current==1|allData{1}.scid.mde_past==1);




sample_patients = sample_patients(idx_scid);

v = 2;
clear sample_controls
for i = 1:numel(allData{v}.sublist)
    sample_controls(i).age = allData{v}.demographics.age(i);
    sample_controls(i).gender = allData{v}.demographics.gender(i);
    sample_controls(i).education = allData{v}.demographics.education(i);
    sample_controls(i).ex = 0;
    sample_controls(i).subject_idx = i;
end

% match samples
alpha = 0.1; % p-value threshold for stopping rule
target_ratio = 1; % minimum sample size ratio patient/control (e.g. 1.5 means 50% more patients than controls)
max_iter = 500; % maximum number of iterations to run

clear current_p
for i = 1:max_iter

    % initial checks
    idx0 = find([sample_controls.ex]==0); % find controls not yet excluded
    idx1 = find([sample_patients.ex]==0); % find patients not yet excluded
    check_ratio = (length(idx1)/length(idx0)) >= target_ratio; % check if ratio rule met

    % display progress
    disp(['Matching samples by exclusion. N(Controls)=', num2str(length(idx0)),'. N(Patients)=', num2str(length(idx1)), '.']);

    % current group differences (p-values)
    [~,x,~,~] = prop_test([sum([sample_patients(idx1).gender]==0),sum([sample_controls(idx0).gender]==0)], ...
        [length(idx1),length(idx0)],'false'); current_p(1,i) = x; % gender
    [x,~,~] = ranksum([sample_patients(idx1).age]',[sample_controls(idx0).age]'); current_p(2,i) = x; % age
    [x,~,~] = ranksum([sample_patients(idx1).education]',[sample_controls(idx0).education]'); current_p(3,i) = x; % education

    % check if stopping rule met:
    if target_ratio == 1 % if aiming for perfect match
        stop = (sum(current_p(1,i)>=alpha)>0 && ...  % gender matched at least once
            sum(current_p(2,i)>=alpha)>0 && ...  % age matched at least once
            sum(current_p(3,i)>=alpha)>0) && ... % education matched at least once
            length(idx0) == length(idx1); % samples are currently same size
    elseif target_ratio ~= 1 % if aiming for other ratio
        stop = (sum(current_p(1,i)>=alpha)>0 && ...
            sum(current_p(2,i)>=alpha)>0 && ...
            sum(current_p(3,i)>=alpha)>0) && ...
            check_ratio == 1; % minimum ratio rule met
    end

    if stop == 1 % if stopping rule met

        break % stop matching

    elseif stop == 0 && check_ratio == 0 % elseif stopping rule not met and ratio smaller than target

        % calculate new test statistic on each iteration
        clear new_stat
        for j = 1:length(idx0)

            % exclude subject j from control sample
            idx00 = idx0; idx00(j) = [];

            % calculate test statistics without subject j
            [~,~,x,~] = prop_test([sum([sample_patients(idx1).gender]==0),sum([sample_controls(idx00).gender]==0)], ...
                [length(idx1),length(idx00)],'false'); new_stat(1,j) = abs(x); % gender (chi-squared)
            [~,~,x] = ranksum([sample_patients(idx1).age]',[sample_controls(idx00).age]'); new_stat(2,j) = abs(x.zval); % age (z)
            [~,~,x] = ranksum([sample_patients(idx1).education]',[sample_controls(idx00).education]'); new_stat(3,j) = abs(x.zval); % education (z)
        end

        % select subject from control sample to exclude
        combined_stat = sum(new_stat(current_p(:,i)<alpha,:),1); % calculate combined stat (check inclusion threshold)
        to_exclude = find(combined_stat==min(combined_stat),1,'first'); % find subject to minimise combined stat
        sample_controls(idx0(to_exclude)).ex = 1; % mark this subject for exclusion

    elseif stop == 0 && check_ratio == 1 % elseif stopping rule not met and ratio larger than target

        % calculate new test statistic on each iteration
        clear new_stat
        for j = 1:length(idx1)

            % exclude subject j from patients sample
            idx11 = idx1; idx11(j) = [];

            % calculate test statistics without subject j
            [~,~,x,~] = prop_test([sum([sample_patients(idx11).gender]==0),sum([sample_controls(idx0).gender]==0)], ...
                [length(idx11),length(idx0)],'false'); new_stat(1,j) = abs(x); % gender (chi-squared)
            [~,~,x] = ranksum([sample_patients(idx11).age]',[sample_controls(idx0).age]'); new_stat(2,j) = abs(x.zval); % age (z)
            [~,~,x] = ranksum([sample_patients(idx11).education]',[sample_controls(idx0).education]'); new_stat(3,j) = abs(x.zval); % education (z)
        end

        % select subject from patient sample to exclude
        combined_stat = sum(new_stat(current_p(:,i)<alpha,:),1); % calculate combined stat (check inclusion threshold)
        to_exclude = find(combined_stat==min(combined_stat),1,'first'); % find subject to minimise combined stat
        sample_patients(idx1(to_exclude)).ex = 1; % mark this subject for exclusion

    end

end
sample_controls_full = sample_controls; % store full control sample
sample_patients_full = sample_patients; % store full patient sample
sample_controls = sample_controls([sample_controls.ex]==0); % exclude selected subjects from control sample
sample_patients = sample_patients([sample_patients.ex]==0); % exclude selected subjects from patient sample
% display message
if i<max_iter
    disp('Samples matched!');
    disp(['Final N(Controls)=', num2str(length(sample_controls)),'.']);
    disp(['Final N(Patients)=', num2str(length(sample_patients)),'.']);
elseif i==max_iter
    disp('Maximum iterations reached. Unable to match samples.');
end

match_idx.all = {[sample_patients.subject_idx]', [sample_controls.subject_idx]'};


% select data based on match_idx
clear matchData nonmatchData
for v = 1:2

    idx_match = match_idx.all{v};

    matchData{v}.sublist = allData{v}.sublist(idx_match);

    matchData{v}.demographics.gender = allData{v}.demographics.gender(idx_match);
    matchData{v}.demographics.age = allData{v}.demographics.age(idx_match);
    matchData{v}.demographics.education = allData{v}.demographics.education(idx_match);

    matchData{v}.questionnaire.PHQ_total = allData{v}.questionnaire.PHQ_total(idx_match,:);
    matchData{v}.questionnaire.MASQ_anhedonic_depression = allData{v}.questionnaire.MASQ_anhedonic_depression(idx_match,:);
    matchData{v}.questionnaire.GAD_total = allData{v}.questionnaire.GAD_total(idx_match,:);
    matchData{v}.questionnaire.AMI_behavioral = allData{v}.questionnaire.AMI_behavioral(idx_match,:);

    matchData{v}.questionnaire.PHQ_item = allData{v}.questionnaire.PHQ_item(idx_match,:,:);
    matchData{v}.questionnaire.MASQ_anhedonic_depression_item = allData{v}.questionnaire.MASQ_anhedonic_depression_item(idx_match,:,:);
    matchData{v}.questionnaire.GAD_item = allData{v}.questionnaire.GAD_item(idx_match,:,:);
    matchData{v}.questionnaire.AMI_behavioral_item = allData{v}.questionnaire.AMI_behavioral_item(idx_match,:,:);

    matchData{v}.questionnaire.PHQ_distress = allData{v}.questionnaire.PHQ_distress(idx_match,:);
    matchData{v}.questionnaire.GAD_distress = allData{v}.questionnaire.GAD_distress(idx_match,:);

    matchData{v}.behavior.choice_isGood = allData{v}.behavior.choice_isGood(idx_match,:,:);
    matchData{v}.behavior.choice_pGood_smooth = allData{v}.behavior.choice_pGood_smooth(idx_match,:,:);
    matchData{v}.behavior.choice_pGood_average = allData{v}.behavior.choice_pGood_average(idx_match,:);
    matchData{v}.behavior.choice_pStay_average = allData{v}.behavior.choice_pStay_average(idx_match,:);

    matchData{v}.behavior.happiness = allData{v}.behavior.happiness(idx_match,:,:);
    matchData{v}.behavior.happiness_mean = allData{v}.behavior.happiness_mean(idx_match,:);
    matchData{v}.behavior.happiness_backfilled = allData{v}.behavior.happiness_backfilled(idx_match,:,:);
    matchData{v}.behavior.happiness_interp = allData{v}.behavior.happiness_interp(idx_match,:,:);

    matchData{v}.model_learning{1}.parameter = allData{v}.model_learning{1}.parameter(idx_match,:);
    matchData{v}.model_learning{1}.pseudo_r2 = allData{v}.model_learning{1}.pseudo_r2(idx_match,:);

    matchData{v}.model_learning{2}.parameter = allData{v}.model_learning{2}.parameter(idx_match,:);
    matchData{v}.model_learning{3}.parameter = allData{v}.model_learning{3}.parameter(idx_match,:);

    matchData{v}.model_learning{1}.choice_pGood = allData{v}.model_learning{1}.choice_pGood(idx_match,:,:);
    matchData{v}.model_learning{2}.choice_pGood = allData{v}.model_learning{2}.choice_pGood(idx_match,:,:);
    matchData{v}.model_learning{3}.choice_pGood = allData{v}.model_learning{3}.choice_pGood(idx_match,:,:);

    matchData{v}.model_happiness_raw{1}.parameter = allData{v}.model_happiness_raw{1}.parameter(idx_match,:);
    matchData{v}.model_happiness_raw{1}.pseudo_r2 = allData{v}.model_happiness_raw{1}.pseudo_r2(idx_match,:);
    matchData{v}.model_happiness_raw{1}.trial_happiness_pred = allData{v}.model_happiness_raw{m}.trial_happiness_pred(idx_match,:,:);

    matchData{v}.demographics.diagnosis_phq = allData{v}.demographics.diagnosis_phq(idx_match,:);

    matchData{v}.redcap_info.antidepressant = allData{v}.redcap_info.antidepressant(idx_match,:);
    matchData{v}.redcap_info.antianxiety = allData{v}.redcap_info.antianxiety(idx_match,:);
    matchData{v}.redcap_info.smoke_history = allData{v}.redcap_info.smoke_history(idx_match,:);
    matchData{v}.redcap_info.substance_history = allData{v}.redcap_info.substance_history(idx_match,:);

    if v==1
        list_var = fieldnames( allData{1}.scid);
        for idx_var = 1:numel(list_var)
            varname = list_var{idx_var};
            matchData{v}.scid.(varname) = allData{v}.scid.(varname)(idx_match,:);
        end

    end

    % factor scores
    for idx_method = 1:nMethod

        % method_name
        method_name = list_method{idx_method};

        for idx_rotation = 1:nRotation

            % rotation_type
            rotation_type = list_rotation{idx_rotation};

            matchData{v}.factor_score.(method_name).(rotation_type) = allData{v}.factor_score.(method_name).(rotation_type)(idx_match,:,:);
        end
    end

end


nonmatchData = allData;



%% output survey data for EFA/PCA in R
% list_item_name = {
%     'phq_1';
%     'phq_2';
%     'phq_3';
%     'phq_4';
%     'phq_5';
%     'phq_6';
%     'phq_7';
%     'phq_8';
%     'phq_9';
%     'masq_anhedonia_1';
%     'masq_anhedonia_2';
%     'masq_anhedonia_3';
%     'masq_anhedonia_4';
%     'masq_anhedonia_5';
%     'masq_anhedonia_6';
%     'masq_anhedonia_7';
%     'masq_anhedonia_8';
%     'masq_anhedonia_9';
%     'masq_anhedonia_10';
%     'gad_1';
%     'gad_2';
%     'gad_3';
%     'gad_4';
%     'gad_5';
%     'gad_6';
%     'gad_7';
%     'ami_behavior_1';
%     'ami_behavior_2';
%     'ami_behavior_3';
%     'ami_behavior_4';
%     'ami_behavior_5';
%     'ami_behavior_6';
%     };
% 
% %%%%% nonmatch %%%%%
% for v = 1:3
% 
%     version_data = list_version{v,1};
%     nSurvey_max = list_version{v,5};
% 
%     nSub = size(allData{v}.questionnaire.PHQ_total,1);
% 
%     surveyData = [];
%     time_idx = [];
%     version_idx = [];
%     subID = [];
%     for i = 1:nSurvey_max
% 
%         temp_surveyData = [allData{v}.questionnaire.PHQ_item(:,:,i),...
%             allData{v}.questionnaire.MASQ_anhedonic_depression_item(:,:,i),...
%             allData{v}.questionnaire.GAD_item(:,:,i),...
%             allData{v}.questionnaire.AMI_behavioral_item(:,:,i)];
% 
%         surveyData = [surveyData; temp_surveyData];
% 
%         time_idx = [time_idx; ones(nSub,1)*i];
% 
%         subID = [subID; cellfun(@str2num, allData{v}.sublist)];
% 
%     end
%     version_idx = ones(numel(time_idx),1)*v;
% 
%     % convert to table
%     mergedData = [version_idx, subID, time_idx, surveyData];
%     T_survey = array2table(mergedData,...
%         'VariableNames', ['version'; 'subID'; 'time'; list_item_name]);
% 
%     % output data
%     outputfile = fullfile(dirSurvey, sprintf('surveyData_all_%s.csv', version_data));
%     writetable(T_survey, outputfile);
% 
% end
% 
% 
% 
% %%%%% matched %%%%%
% for v = 1:2
% 
%     version_data = list_version{v,1};
%     nSurvey_max = list_version{v,5};
% 
%     nSub = size(matchData{v}.questionnaire.PHQ_total,1);
% 
%     surveyData = [];
%     time_idx = [];
%     version_idx = [];
%     subID = [];
%     for i = 1:nSurvey_max
% 
%         temp_surveyData = [matchData{v}.questionnaire.PHQ_item(:,:,i),...
%             matchData{v}.questionnaire.MASQ_anhedonic_depression_item(:,:,i),...
%             matchData{v}.questionnaire.GAD_item(:,:,i),...
%             matchData{v}.questionnaire.AMI_behavioral_item(:,:,i)];
% 
%         surveyData = [surveyData; temp_surveyData];
% 
%         time_idx = [time_idx; ones(nSub,1)*i];
% 
%         subID = [subID; cellfun(@str2num, matchData{v}.sublist)];
% 
%     end
%     version_idx = ones(numel(time_idx),1)*v;
% 
%     % convert to table
%     mergedData = [version_idx, subID, time_idx, surveyData];
%     T_survey = array2table(mergedData,...
%         'VariableNames', ['version'; 'subID'; 'time'; list_item_name]);
% 
%     % output data
%     outputfile = fullfile(dirSurvey, sprintf('surveyData_matched_%s.csv', version_data));
%     writetable(T_survey, outputfile);
% 
% end




%% select dataset: match samples or all samples (nonmatch)
clear allData
dataset_name = 'match';
% dataset_name = 'nonmatch';

switch dataset_name
    case {'match'}
        allData = matchData;
    case {'nonmatch'}
        allData = nonmatchData;
end

%% organize data for longitudinal analysis

switch dataset_name
    case {'nonmatch'}

        % select data based on match_idx
        clear longitudinalData
        longitudinalData{3} = allData{3};

        sublist_monthly = allData{3}.sublist;
        sublist_dense = allData{1}.sublist;
        nSub_monthly = numel(sublist_monthly);

        % reorder denseSampling based on the order of monthly
        subject_order = NaN(nSub_monthly,1);
        for s = 1:nSub_monthly

            subname = sublist_monthly{s};
            idx_subject = strcmp(sublist_dense, subname);
            subject_order(s,1) = find(idx_subject);

        end
        idx_match = subject_order;

        v = 1;

        longitudinalData{v}.sublist = allData{v}.sublist(idx_match);

        longitudinalData{v}.demographics.gender = allData{v}.demographics.gender(idx_match);
        longitudinalData{v}.demographics.age = allData{v}.demographics.age(idx_match);
        longitudinalData{v}.demographics.education = allData{v}.demographics.education(idx_match);

        longitudinalData{v}.questionnaire.PHQ_total = allData{v}.questionnaire.PHQ_total(idx_match,:);
        longitudinalData{v}.questionnaire.MASQ_anhedonic_depression = allData{v}.questionnaire.MASQ_anhedonic_depression(idx_match,:);
        longitudinalData{v}.questionnaire.GAD_total = allData{v}.questionnaire.GAD_total(idx_match,:);
        longitudinalData{v}.questionnaire.AMI_behavioral = allData{v}.questionnaire.AMI_behavioral(idx_match,:);

        longitudinalData{v}.questionnaire.PHQ_item = allData{v}.questionnaire.PHQ_item(idx_match,:,:);
        longitudinalData{v}.questionnaire.MASQ_anhedonic_depression_item = allData{v}.questionnaire.MASQ_anhedonic_depression_item(idx_match,:,:);
        longitudinalData{v}.questionnaire.GAD_item = allData{v}.questionnaire.GAD_item(idx_match,:,:);
        longitudinalData{v}.questionnaire.AMI_behavioral_item = allData{v}.questionnaire.AMI_behavioral_item(idx_match,:,:);

        longitudinalData{v}.questionnaire.PHQ_distress = allData{v}.questionnaire.PHQ_distress(idx_match,:);
        longitudinalData{v}.questionnaire.GAD_distress = allData{v}.questionnaire.GAD_distress(idx_match,:);

        longitudinalData{v}.behavior.choice_isGood = allData{v}.behavior.choice_isGood(idx_match,:,:);
        longitudinalData{v}.behavior.choice_pGood_smooth = allData{v}.behavior.choice_pGood_smooth(idx_match,:,:);
        longitudinalData{v}.behavior.choice_pGood_average = allData{v}.behavior.choice_pGood_average(idx_match,:);
        longitudinalData{v}.behavior.choice_pStay_average = allData{v}.behavior.choice_pStay_average(idx_match,:);

        longitudinalData{v}.behavior.happiness = allData{v}.behavior.happiness(idx_match,:,:);
        longitudinalData{v}.behavior.happiness_mean = allData{v}.behavior.happiness_mean(idx_match,:);
        longitudinalData{v}.behavior.happiness_backfilled = allData{v}.behavior.happiness_backfilled(idx_match,:,:);
        longitudinalData{v}.behavior.happiness_interp = allData{v}.behavior.happiness_interp(idx_match,:,:);

        longitudinalData{v}.model_learning{1}.parameter = allData{v}.model_learning{1}.parameter(idx_match,:);
        longitudinalData{v}.model_learning{2}.parameter = allData{v}.model_learning{2}.parameter(idx_match,:);
        longitudinalData{v}.model_learning{3}.parameter = allData{v}.model_learning{3}.parameter(idx_match,:);
        longitudinalData{v}.model_happiness_raw{1}.parameter = allData{v}.model_happiness_raw{1}.parameter(idx_match,:);
        longitudinalData{v}.model_happiness_raw{1}.trial_happiness_pred = allData{v}.model_happiness_raw{1}.trial_happiness_pred(idx_match,:,:);

        longitudinalData{v}.redcap_info.antidepressant = allData{v}.redcap_info.antidepressant(idx_match,:);
        longitudinalData{v}.redcap_info.antianxiety = allData{v}.redcap_info.antianxiety(idx_match,:);
        longitudinalData{v}.redcap_info.smoke_history = allData{v}.redcap_info.smoke_history(idx_match,:);
        longitudinalData{v}.redcap_info.substance_history = allData{v}.redcap_info.substance_history(idx_match,:);


        list_var = fieldnames(allData{v}.scid);
        for idx_var = 1:numel(list_var)
            varname = list_var{idx_var};
            longitudinalData{v}.scid.(varname) = allData{v}.scid.(varname)(idx_match,:);
        end

        % factor scores
        for idx_method = 1:nMethod

            % method_name
            method_name = list_method{idx_method};

            for idx_rotation = 1:nRotation

                % rotation_type
                rotation_type = list_rotation{idx_rotation};

                % select
                longitudinalData{v}.factor_score.(method_name).(rotation_type) = allData{v}.factor_score.(method_name).(rotation_type)(idx_match,:,:);
            end
        end



        % copy scid info and redcap info from denseSampling to monthly
        longitudinalData{3}.scid = longitudinalData{1}.scid;
        longitudinalData{3}.redcap_info = longitudinalData{1}.redcap_info;

end

allData;


%% table 1: demographic & survey
% current_data = nonmatchData;
current_data = matchData;


%%%%% depressed %%%%%
v = 1;
list_block = list_version{v,2};
x1 = [
    current_data{v}.demographics.gender==1,...
    current_data{v}.demographics.age,...
    current_data{v}.demographics.education,...
    current_data{v}.questionnaire.PHQ_total(:,1),...
    current_data{v}.questionnaire.MASQ_anhedonic_depression(:,1),...
    current_data{v}.questionnaire.GAD_total(:,1),...
    current_data{v}.questionnaire.AMI_behavioral(:,1)];
nansum(x1)
[nanmean(x1);nanstd(x1)]


tabulate(current_data{v}.scid.completed)
sum(current_data{v}.scid.mde_current==1 | current_data{v}.scid.mde_past==1)

sum(current_data{v}.scid.mde_current==1)
sum(current_data{v}.scid.mde_past==1)

sum(current_data{v}.scid.isRecurrent==1)
sum(current_data{v}.scid.isRecurrent==0)

sum(current_data{v}.redcap_info.antianxiety==1 | current_data{v}.redcap_info.antidepressant==1)
sum(current_data{v}.redcap_info.antianxiety==0 & current_data{v}.redcap_info.antidepressant==0)

tabulate(current_data{v}.scid.mdd_lifetime)
sum(current_data{v}.scid.mdd_lifetime>0)

sum(current_data{v}.scid.pdd==1)
sum(current_data{v}.scid.gad==1)
sum(current_data{v}.scid.agoraphobia==1)
sum(current_data{v}.scid.social_anxiety_disorder==1)
sum(current_data{v}.scid.panic_disorder_current==1 | current_data{v}.scid.panic_disorder_past==1)
sum(current_data{v}.scid.bipolar_1==1)
sum(current_data{v}.scid.bipolar_2==1)
sum(current_data{v}.scid.ocd==1)
sum(current_data{v}.scid.adhd==1)
sum(current_data{v}.scid.alcohol_use_disorder==1)
sum(current_data{v}.scid.substance_use_disorder==1)



x1_data = [
    nanmean(nanmean(current_data{v}.behavior.choice_isGood(:,[1:30],:),2),3)*100,...
    nanmean(nanmean(current_data{v}.behavior.happiness(:,[1:30],:),2),3)];
[nanmean(x1_data);nanstd(x1_data)]

x1_param = [
    current_data{v}.model_learning{1}.parameter(:,2),...
    nanmean(current_data{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)];
[nanmean(x1_param);nanstd(x1_param)]



%%%%% non-depressed %%%%%
v = 2;
list_block = list_version{v,2};
x2 = [
    current_data{v}.demographics.gender==1,...
    current_data{v}.demographics.age,...
    current_data{v}.demographics.education,...
    current_data{v}.questionnaire.PHQ_total(:,1),...
    current_data{v}.questionnaire.MASQ_anhedonic_depression(:,1),...
    current_data{v}.questionnaire.GAD_total(:,1),...
    current_data{v}.questionnaire.AMI_behavioral(:,1)];
nansum(x2)
[nanmean(x2);nanstd(x2)]
% [rho,pval] = corr(x2,...
%     'type', 'spearman',...
%     'Rows','pairwise')

x2_data = [
    nanmean(nanmean(current_data{v}.behavior.choice_isGood(:,[1:30],:),2),3)*100,...
    nanmean(nanmean(current_data{v}.behavior.happiness(:,[1:30],:),2),3)];
[nanmean(x2_data);nanstd(x2_data)]

x2_param = [
    current_data{v}.model_learning{1}.parameter(:,2),...
    nanmean(current_data{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)];
[nanmean(x2_param);nanstd(x2_param)]



% chi-square: gender
n1 = sum(x1(:,1));
N1 = numel(x1(:,1));
n2 = sum(x2(:,1));
N2 = numel(x2(:,1));
v1 = [repmat('a',N1,1); repmat('b',N2,1)];
v2 = [repmat(1,n1,1); repmat(2,N1-n1,1); repmat(1,n2,1); repmat(2,N2-n2,1)];
[tbl,chi2stat,pval] = crosstab(v1,v2)


% ranksum: demographic
pval_all = NaN(size(x1,2),1);
zval_all = NaN(size(x1,2),1);
for i = 1:size(x1,2)
    [pval,h,stats] = ranksum(x1(:,i),x2(:,i));
    zval_all(i) = stats.zval;
    pval_all(i) = pval;
end
[zval_all, pval_all]


% ranksum: data
pval_all = NaN(size(x1_data,2),1);
zval_all = NaN(size(x1_data,2),1);
for i = 1:size(x1_data,2)
    [pval,h,stats] = ranksum(x1_data(:,i),x2_data(:,i));
    zval_all(i) = stats.zval;
    pval_all(i) = pval;
end
[zval_all, pval_all]

% % ranksum: parameter
% pval_all = NaN(size(x1_param,2),1);
% zval_all = NaN(size(x1_param,2),1);
% for i = 1:size(x1_param,2)
%     [pval,h,stats] = ranksum(x1_param(:,i),x2_param(:,i));
%     zval_all(i) = stats.zval;
%     pval_all(i) = pval;
% end
% [zval_all, pval_all]








%% check: EFA/PCA estimated from R
clear T_factor_loading


nFactor = 3;
% nFactor = 2;

list_method = {'efa', 'pca'};
% list_method = {'pca'};
nMethod = numel(list_method);

list_rotation = {'none', 'oblimin', 'varimax'};
% list_rotation = {'none', 'oblimin'};
% list_rotation = {'none'};
nRotation = numel(list_rotation);

list_refData = {
    'match_both_denseSampling_remote';
    'match_depression_denseSampling_remote';
    'match_community_remote';
    };
nRefData = numel(list_refData);


for idx_ref = 1:nRefData

    refData = list_refData{idx_ref};

    for idx_method = 1:nMethod

        % method_name
        method_name = list_method{idx_method};

        for idx_rotation = 1:nRotation

            % rotation_type
            rotation_type = list_rotation{idx_rotation};

            % read loading
            filename =  sprintf('%s_%s_%s_%dfactor_loading.csv',...
                method_name, rotation_type, refData, nFactor);

            switch method_name
                case {'efa'}
                    filename = fullfile(dirEFA, filename);
                case {'pca'}
                    filename = fullfile(dirPCA, filename);
            end
            T_data = readtable(filename);
            T_data(:,1) = [];

            T_factor_loading.(refData).(method_name).(rotation_type) = T_data.Variables;

        end
    end
end








%%%%% component coeff %%%%%
refData = 'match_both_denseSampling_remote';
% refData = 'match_depression_denseSampling_remote';
% refData = 'match_community_remote';


list_color_survey = {
    [251,180,174]/255;
    [179,205,227]/255;
    [204,235,197]/255;
    [222,203,228]/255;
    };

list_idx_survey = [
    ones(9,1);
    ones(10,1)*2;
    ones(7,1)*3;
    ones(6,1)*4;
    ];
nItem = numel(list_idx_survey);

for idx_method = 1:nMethod

    method_name = list_method{idx_method};

    for idx_rotation = 1:nRotation

        rotation_type = list_rotation{idx_rotation};

        combined_data_coeff =  T_factor_loading.(refData).(method_name).(rotation_type);

        nFactor = size(combined_data_coeff,2);

        figure;
        fg = fig_setting_default();

        % fg.pp(3) = fg.pp(3)*1.2;
        % fg.pp(4) = fg.pp(4)*(nFactor*0.7);

        fg.pp(3) = fg.pp(3)*(nFactor*0.6);
        fg.pp(4) = fg.pp(4)*0.5;
        

        set(gcf,...
            'Position',fg.pp,...
            'PaperPosition', fg.pp,...
            'PaperSize', fg.pp([3:4]));
        set(gcf, 'PaperPositionMode', 'Auto');

        for i = 1:nFactor

            clear h_data
            

            subplot(1,nFactor,i);
            hold on

            for j = 1:nItem

                idx_survey = list_idx_survey(j);

                xData = j;
                yData = combined_data_coeff(j,i);
                h = bar(xData, yData,'barwidth',1,'linewidth',2);

                h.FaceColor = list_color_survey{idx_survey};
                h.EdgeColor = 'k';

                h_data(idx_survey) = h;

            end
            hold off

            set(gca,'fontsize',24,'linewidth',2);


            % ylim([-0.6,0.6]);
            % set(gca, 'YTick', [-0.6:0.3:0.6]);

            ylim([-1,1]);
            set(gca, 'YTick', [-1:0.5:1]);

            xlabel('Item');

            if i==1
                ylabel('Loadings');
            end

            switch method_name
                case {'efa'}

                    % title(sprintf('Factor %d',i));
                    title(sprintf('F%d',i));

                case {'pca'}
                    % title(sprintf('PC %d',i));
                    title(sprintf('PC%d',i));
            end

            % switch i
            %     case {1}
            %         title('General depression dimension');
            %     case {2}
            %         title('Anhedonia dimension');
            % end


            % fig_file = fullfile(dirFig, sprintf('%s_%s_%s',dataset_name));
            % print(fig_file, '-dpdf');



            % if i==1
            %     legend(h_data, {'PHQ', 'MASQ-anhedonia', 'GAD', 'AMI-behavioral'},...
            %         'location', 'EastOutside',...
            %         'fontsize', 32);
            %     fig_file = fullfile(dirFig, 'legend_factor_component');
            %     print(fig_file, '-dpdf');
            % end

        end

        fig_file = fullfile(dirFig, sprintf('%s_%s_%s',dataset_name, method_name, rotation_type));
        print(fig_file, '-dpdf');


    end % end of rotation
end % end of method




%%%%% correlation between rotation %%%%%
% refData = 'match_both_denseSampling_remote';
% refData = 'match_depression_denseSampling_remote';
% refData = 'match_community_remote';

refData = 'match_both_denseSampling_remote';
% refData = 'match_depression_denseSampling_remote';
% refData = 'match_community_remote';
method_name = 'pca';
rotation_type = 'none';
% method_name = 'efa';
% rotation_type = 'varimax';
% method_name = 'efa';
% rotation_type = 'oblimin';
x1 = T_factor_loading.(refData).(method_name).(rotation_type);
% [rho,pval] = corr(x1, 'type', 'spearman')


% refData = 'match_both_denseSampling_remote';
% refData = 'match_depression_denseSampling_remote';
refData = 'match_community_remote';
method_name = 'pca';
rotation_type = 'none';
% method_name = 'efa';
% rotation_type = 'none';
% method_name = 'efa';
% rotation_type = 'varimax';
% method_name = 'efa';
% rotation_type = 'oblimin';
x2 = T_factor_loading.(refData).(method_name).(rotation_type);
% [rho,pval] = corr(x2, 'type', 'spearman')

[rho,pval] = corr(x1,x2,'type','pearson')

[rho,pval] = corr(x1(:,1),x2,'type','pearson')
[rho,pval] = corr(x1(:,2),x2,'type','pearson')
[rho,pval] = corr(x1(:,3),x2,'type','pearson')


% [rho,pval] = corr(x1(:,1),x2,'type','spearman')
% [rho,pval] = corr(x1(:,2),x2,'type','spearman')
% [rho,pval] = corr(x1(:,3),x2,'type','spearman')





%%%%% group difference %%%%%
clear T_factor_score

nFactor = 3;

list_refData = {
    'refMatch';
    % 'refMDD';
    };
nRefData = numel(list_refData);

list_method = {'efa', 'pca'};
% list_method = {'efa'};
% list_method = {'pca'};
nMethod = numel(list_method);

list_rotation = {'none', 'oblimin', 'varimax'};
% list_rotation = {'none'};
nRotation = numel(list_rotation);


for idx_ref = 1:nRefData


    refData = list_refData{idx_ref};

    
    for idx_method = 1:nMethod

        % method_name
        method_name = list_method{idx_method};

        for idx_rotation = 1:nRotation

            % rotation_type
            rotation_type = list_rotation{idx_rotation};

            T_temp = [];

            % read scores: depression
            filename =  sprintf('%s_%s_%s_%dfactor_match_depression_denseSampling_remote_score.csv',...
                refData, method_name, rotation_type, nFactor);

            switch method_name
                case {'efa'}
                    filename = fullfile(dirEFA, filename);
                case {'pca'}
                    filename = fullfile(dirPCA, filename);
            end
            T_data = readtable(filename);
            T_data = T_data(T_data.time==1,:); % keep time 1
            T_temp = [T_temp; T_data];

            % read scores: community
            filename =  sprintf('%s_%s_%s_%dfactor_match_community_remote_score.csv',...
                refData, method_name, rotation_type, nFactor);

            switch method_name
                case {'efa'}
                    filename = fullfile(dirEFA, filename);
                case {'pca'}
                    filename = fullfile(dirPCA, filename);
            end
            T_data = readtable(filename);
            T_data = T_data(T_data.time==1,:); % keep time 1
            T_temp = [T_temp; T_data];

            % merge
            T_factor_score.(refData).(method_name).(rotation_type) = T_temp;

        end
    end


end



% comparison
% method_name = 'pca';
% rotation_type = 'none';

% method_name = 'efa';
% rotation_type = 'varimax';

method_name = 'efa';
rotation_type = 'oblimin';

current_data = T_factor_score.(refData).(method_name).(rotation_type);
% x1 = current_data(current_data.version==1,{'F1','F2'}).Variables;
% x2 = current_data(current_data.version==2,{'F1','F2'}).Variables;
x1 = current_data(current_data.version==1,{'F1','F2','F3'}).Variables;
x2 = current_data(current_data.version==2,{'F1','F2','F3'}).Variables;

[rho,pval] = corr([x1;x2],'type','pearson','rows','pairwise')

nFactor = size(x1,2)
pval_all = NaN(nFactor,1);
for i = 1:nFactor
    pval = ranksum(x1(:,i), x2(:,i));
    pval_all(i) = pval;
end
[nanmean(x1)', nanmean(x2)']
pval_all



x1 = T_factor_score.refMatch.pca.none(:, {'F1','F2'}).Variables;
x2 = T_factor_score.refMDD.pca.none(:, {'F1','F2'}).Variables;
[rho,pval] = corr(x1, x2,'type','spearman','rows','pairwise')







%% fig 1b: learning performance
list_trial = [1:30];

split_type = 'group';

list_color = {
    [1.0000    0.2    0.2]; % light red
    [0.4,0.4,0.4]; % dark gray
    };
text_legend = {
    'MDE';
    'Control';
    };

yData = [];
yData_model = [];

dummy_group = [];



for v = 1:2

    list_block = list_version{v,2};
    nBlock = numel(list_block);
    nSurvey_max = list_version{v,5};

    % data
    behavior_data = nanmean(allData{v}.behavior.choice_pGood_smooth(:,list_trial,:),3);
    yData = [yData; behavior_data];

    nSub = size(behavior_data,1);
    dummy_group = [dummy_group; ones(nSub,1)*(v-2)*-1];


end

q_val = dummy_group;


clear h_data nSub_group
figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*1.2;
fg.pp(4) = fg.pp(4)*1.1;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on

subject_data = yData;
subject_data = subject_data*100;

subject_data_model = yData_model;
subject_data_model = subject_data_model*100;

% list_cutoff = prctile(q_val, [0:20:100]); % 20%
val_median = median(q_val);

idx = 0;
for g = 1:2

    switch g
        case {1}
            switch split_type
                case {'group'}
                    idx_select = (q_val==1);
                otherwise
                    idx_select = (q_val>val_median);
            end
        case {2}
            switch split_type
                case {'group'}
                    idx_select = (q_val==0);
                otherwise
                    idx_select = (q_val<=val_median);
            end
    end
    current_data = subject_data(idx_select,:);

    nSub = size(current_data,1);

    meanData = nanmean(current_data,1);
    semData = nanstd(current_data,0,1)./sqrt(nSub);

    %%%%% data %%%%%
    [hl, hp] = boundedline(...
        list_trial, meanData, semData,...
        'alpha');

    set(hl,...
        'Linesmoothing', 'on',...
        'Color', list_color{g},...
        'LineStyle', '-',...
        'LineWidth', 6);

    set(hp,...
        'Linesmoothing', 'on',...
        'FaceColor', list_color{g});

    idx = idx + 1;
    h_data(idx) = hl;


end
set(gca,'fontsize', 32, 'linewidth', 2);
ylabel('Learning performance (%)');
xlim([0,31]);

yrange = [40,100];
ylim(yrange);
xlabel('Trial number');
set(gca,'XTick',[0:10:30],...
    'YTick',[yrange(1):20:yrange(2)]);

h_legend = legend(h_data, text_legend,...
    'fontsize', 32,...
    'location', 'SouthEast');



% output figure
fig_file = fullfile(dirFig, sprintf('%s_behavior_learning_data', dataset_name));
print(fig_file, '-dpdf');







%% fig 1c: happiness average
list_color = {
    [0.8    0.15    0.15]; % red
    [0.7216, 0.7216, 0.7216]; % light gray
    };

clear h_data
figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*0.7;
fg.pp(4) = fg.pp(4)*1.1;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on

clear group_data
for v = 1:2

    switch v
        case {1}
            list_trial = [1:30];
        case {2}
            list_trial = [1:30];
    end
    subject_data = nanmean(nanmean(allData{v}.behavior.happiness(:,[list_trial],:),3),2);

    subject_data = subject_data;

    nSub = size(subject_data,1);

    group_data{v} = subject_data;

    meanData = nanmean(subject_data,1);
    semData = nanstd(subject_data,0,1)./sqrt(nSub);

    %%%%% data %%%%%
    xData = v;
    yData = meanData;
    yData_sem = semData;
    h = bar(xData, yData,...
        'linewidth', 2,...
        'barwidth', 0.4,...
        'facecolor', list_color{v},...
        'edgecolor', 'k');

    errorbar(xData, yData, yData_sem,...
        'linestyle', 'none',...
        'linewidth', 2,...
        'color', 'k',...
        'CapSize', 16);

end
set(gca,'fontsize', 32, 'linewidth', 2);
ylabel('Momentary mood');
xlim([0.5,2.5]);

yrange = [25,75];
yscale = max(yrange)-min(yrange);
ylim(yrange);
xlabel('Groups');
set(gca,'XTick',[1,2],'XTickLabel',{'MDE', 'Control'},...
    'YTick',[yrange(1):25:yrange(2)]);



% pval
pval_diff = ranksum(group_data{1},group_data{2})
hold on
if pval_diff<0.05
    if pval_diff<0.001
        text_pval = 'p<.001';
    else
        text_pval = sprintf('p=%.3f',pval_diff);
        text_pval(3) = [];
    end
    xpos = [1:2];
    ypos = max(nanmean(group_data{1}), nanmean(group_data{2}))*[1,1] + yscale*0.1;
    plot(xpos,ypos,...
        'linestyle', '-',...
        'linewidth', 4,...
        'color', 'k');
    text(mean(xpos), mean(ypos), text_pval,...
        'fontsize',20,...
        'horizontalalignment', 'center',...
        'verticalalignment', 'bottom',...
        'color', 'k');

end
hold off

% output figure
fig_file = fullfile(dirFig, sprintf('%s_behavior_avg_happiness', dataset_name));
print(fig_file, '-dpdf');






%% fig 2a: PCA

sample_name = 'match';
% sample_name = 'all';

nFactor = 3;
method_name = 'pca';
rotation_type = 'none';


%%%%% read loading %%%%%
refData = sprintf('%s_both_denseSampling_remote', sample_name);
filename =  sprintf('%s_%s_%s_%dfactor_loading.csv',...
    method_name, rotation_type, refData, nFactor);
filename = fullfile(dirPCA, filename);
T_data = readtable(filename);

T_data(:,1) = [];

pca_loading = T_data.Variables;
pca_loading = pca_loading(:,[1:2]); % keep 2 PCs
combined_data_coeff = pca_loading;


%%%%% read scores %%%%%
switch sample_name
    case {'match'}
        refData = 'refMatch';
    case {'all'}
        refData = 'refAll';
end


T_temp = [];
version_idx = [];

% depression
filename =  sprintf('%s_%s_%s_%dfactor_%s_depression_denseSampling_remote_score.csv',...
    refData, method_name, rotation_type, nFactor, sample_name);
filename = fullfile(dirPCA, filename);

T_data = readtable(filename);
T_data = T_data(T_data.time==1,:); % keep time 1
T_temp = [T_temp; T_data];
version_idx = [version_idx; ones(size(T_data,1),1)];

% community
filename =  sprintf('%s_%s_%s_%dfactor_%s_community_remote_score.csv',...
    refData, method_name, rotation_type, nFactor, sample_name);
filename = fullfile(dirPCA, filename);

T_data = readtable(filename);
T_data = T_data(T_data.time==1,:); % keep time 1
T_temp = [T_temp; T_data];
version_idx = [version_idx; ones(size(T_data,1),1)*2];

pca_score = T_temp.Variables;
pca_score(:,1:3) = []; % remove non-pc columns
pca_score = pca_score(:,[1:2]); % keep 2 PCs
combined_data_score = pca_score;


%%%% component coeff %%%%%
list_color_survey = {
    [251,180,174]/255;
    [179,205,227]/255;
    [204,235,197]/255;
    [222,203,228]/255;
    };

list_idx_survey = [
    ones(9,1);
    ones(10,1)*2;
    ones(7,1)*3;
    ones(6,1)*4;
    ];
nItem = numel(list_idx_survey);
for i = 1:2

    clear h_data
    figure;
    fg = fig_setting_default();
    % fg.pp(3) = fg.pp(3)*1.5;
    % fg.pp(4) = fg.pp(4)*0.8;

    fg.pp(3) = fg.pp(3)*1.2;
    % fg.pp(4) = fg.pp(4)*0.7;
    fg.pp(4) = fg.pp(4)*0.8;

    set(gcf,...
        'Position',fg.pp,...
        'PaperPosition', fg.pp,...
        'PaperSize', fg.pp([3:4]));
    set(gcf, 'PaperPositionMode', 'Auto');
    hold on

    for j = 1:nItem

        idx_survey = list_idx_survey(j);

        xData = j;
        yData = combined_data_coeff(j,i);
        h = bar(xData, yData,'barwidth',1,'linewidth',2);

        h.FaceColor = list_color_survey{idx_survey};
        h.EdgeColor = 'k';

        h_data(idx_survey) = h;

    end
    hold off

    set(gca,'fontsize',32,'linewidth',2);


    % ylim([-0.4,0.4]);
    % set(gca, 'YTick', [-0.3,0,0.3]);

   
    
    xlabel('Item');
    ylabel('Loadings');
    switch i
        case {1}
            ylim([-1,1]);
            set(gca, 'YTick', [-1:0.5:1]);
            title(sprintf('General depression\ndimension'));
        case {2}
            ylim([-0.6,0.6]);
            set(gca, 'YTick', [-0.6:0.3:0.6]);
            title(sprintf('Motivation-anxiety\ncontrast dimension'));
    end


    fig_file = fullfile(dirFig, sprintf('%s_pca_component_%d', sample_name, i));
    print(fig_file, '-dpdf');



    if i==1
        legend(h_data, {'PHQ', 'MASQ-anhedonia', 'GAD', 'AMI-behavioral'},...
            'location', 'EastOutside',...
            'fontsize', 32);
        fig_file = fullfile(dirFig, 'legend_pca_component');
        print(fig_file, '-dpdf');
    end

end



%%%% scatterhist of components %%%%%
list_color = {
    [1.0000    0.2    0.2]; % light red
    [0.4,0.4,0.4]; % dark gray
    };

list_marker = {
    '^';
    'o';
    };

figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*1.2;
fg.pp(4) = fg.pp(4)*1.2;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on
plot([-12,12],[0,0],...
    'linestyle','--',...
    'linewidth', 2,...
    'color', [0.5,0.5,0.5]);
plot([0,0],[-12,12],...
    'linestyle','--',...
    'linewidth', 2,...
    'color', [0.5,0.5,0.5]);

x1 = combined_data_score(:,1);
x2 = combined_data_score(:,2);
h = scatterhist(x1,x2,...
    'Group',version_idx,...
    'kernel','on',...
    'location', 'SouthWest',...
    'linestyle', {'-','-'},...
    'linewidth', [4,4],...
    'Color', {'r','k'},...
    'marker', '^o',...
    'markersize', [8,8],...
    'direction', 'out');

hold off

for v = 1:2

    % scatter
    h(1).Children(v).LineWidth = 0.5;

    h(1).Children(v).Marker = list_marker{3-v};

    h(1).Children(v).MarkerEdgeColor = 'w';
    h(1).Children(v).MarkerFaceColor = list_color{3-v};

    % x-axis
    h(2).Children(v+1).Color = list_color{3-v};

    % y-axis
    h(3).Children(v+1).Color = list_color{3-v};

end

set(gca,'fontsize',28,'linewidth',2);
xlim([-4.5,4.5]);
ylim([-4.5,4.5]);
set(gca, 'Xtick', [-4:2:4], 'Ytick', [-4:2:4]);

xlabel(sprintf('General depression dimension'));
ylabel(sprintf('Motivation-anxiety\ncontrast dimension'));

switch sample_name
    case {'match'}
        legend({'MDE', 'Control'});
    case {'all'}
        legend({'Depressed', 'Non-depressed'});
end

% legend
for v = 1:2
    % scatter
    h(1).Children(v).MarkerSize = 16;
end
fig_file = fullfile(dirFig, 'legend_pca_component_dist');
print(fig_file, '-dpdf');

% data
h(1).Children = h(1).Children([2,1]);
h(2).Children([2,3]) = h(2).Children([3,2]);
h(3).Children([2,3]) = h(3).Children([3,2]);

legend off
for v = 1:2
    % scatter

    switch sample_name
        case {'match'}
            h(1).Children(v).MarkerSize = 8;
        case {'all'}
            h(1).Children(v).MarkerSize = 6;
    end
end
fig_file = fullfile(dirFig, sprintf('%s_pca_component_dist', sample_name));
print(fig_file, '-dpdf');


% group difference
for i = 1:2

    val_all = NaN(2,2);
    stat_all = NaN(1,2);

    idx_select = version_idx==1;
    x1 = combined_data_score(idx_select,i);

    idx_select = version_idx==2;
    x2 = combined_data_score(idx_select,i);

    val_all(1,1) = nanmean(x1);
    val_all(1,2) = nanmean(x2);
    % val_all(2,1) = nanstd(x1);
    % val_all(2,2) = nanstd(x2);


    [pval,h,stats] = ranksum(x1,x2);
    stat_all(1,1) = stats.zval;
    stat_all(1,2) = pval;

    val_all
    stat_all
end





%%%%% explained variance %%%%%
% read data
refData = sprintf('%s_both_denseSampling_remote', sample_name);

filename =  sprintf('%s_%s_%s_allFactor_pVar.csv',...
    method_name, rotation_type, refData);
filename = fullfile(dirPCA, filename);

T_data = readtable(filename);

explained_var = T_data.Variables;
explained_var = explained_var*100;

% figure
list_color = {
    [0.8320, 0.3672, 0]
    [0, 0.4453, 0.6953];
    };
nComp = numel(explained_var);
clear h_data
figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*1.2;
fg.pp(4) = fg.pp(4)*1;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on

plot([1:nComp]', explained_var,...
    'linestyle', '-',...
    'color', 'k',...
    'linewidth', 2,...
    'marker', 'o',...
    'markersize', 12,...
    'markerfacecolor', 'w',...
    'markeredgecolor', 'k');

for i = 1:2
    plot(i,explained_var(i),...
        'linestyle', 'none',...
        'color', 'k',...
        'linewidth', 2,...
        'marker', 'o',...
        'markersize', 12,...
        'markerfacecolor', list_color{i},...
        'markeredgecolor', 'k');
end


hold off

ylim([0,50]);

set(gca,'fontsize', 24, 'linewidth',2);
xlabel('Components')
ylabel('Explained variance (%)');

fig_file = fullfile(dirFig, sprintf('%s_pca_explained', sample_name));
print(fig_file, '-dpdf');







%% fig 2b-c: between-subject effect
list_method = {'efa', 'pca'};
nMethod = numel(list_method);

list_rotation = {'none', 'oblimin'};
nRotation = numel(list_rotation);


factor_score.efa.none = [];
factor_score.efa.oblimin = [];
factor_score.pca.none = [];
factor_score.pca.oblimin = [];



demo = [];
dummy_group = [];
all_param = [];
all_behavior = [];

isCurrentMDE = [];
isPastMDE = [];
isMDE = [];

isRecurrent = [];
isSingle = [];

isAntidepressant = [];
isAntianxiety = [];
isMedicated = [];
isUnmedicated = [];

survey_total = [];

for v = 1:2

    list_block = list_version{v,2};

    nSub = numel(allData{v}.sublist);

    %%%%% factor scores %%%%%
    for idx_method = 1:nMethod

        % method_name
        method_name = list_method{idx_method};

        for idx_rotation = 1:nRotation

            % rotation_type
            rotation_type = list_rotation{idx_rotation};

            data_score = allData{v}.factor_score.(method_name).(rotation_type);
            data_score = nanmean(data_score,3); % average across time

            % mergeData
            factor_score.(method_name).(rotation_type) = [...
                factor_score.(method_name).(rotation_type);
                data_score];

        end
    end

    %%%%% survey total %%%%%
    temp_survey = [nanmean(allData{v}.questionnaire.PHQ_total,2),...
        nanmean(allData{v}.questionnaire.MASQ_anhedonic_depression,2),...
        nanmean(allData{v}.questionnaire.GAD_total,2),...
        nanmean(allData{v}.questionnaire.AMI_behavioral,2)];
    survey_total = [survey_total; temp_survey];


    % scid_info
    % 1 or 0
    if v==1
        isCurrentMDE = [isCurrentMDE; allData{v}.scid.mde_current];
        isPastMDE = [isPastMDE; allData{v}.scid.mde_past];
        isMDE = [isMDE; double(allData{v}.scid.mde_current==1 | allData{v}.scid.mde_past==1)];

        isRecurrent = [isRecurrent; allData{v}.scid.isRecurrent];
        isSingle = [isSingle; 1-allData{v}.scid.isRecurrent];

        isAntidepressant = [isAntidepressant; allData{v}.redcap_info.antidepressant];
        isAntianxiety = [isAntianxiety; allData{v}.redcap_info.antianxiety];

        % either antidepressant=1 or antianxiety=1
        val_medicated = double(allData{v}.redcap_info.antidepressant==1 | allData{v}.redcap_info.antianxiety==1);
        idx_nan = (isnan(allData{v}.redcap_info.antidepressant) & isnan(allData{v}.redcap_info.antianxiety)); % both cannot be nan
        val_medicated(idx_nan) = NaN;
        isMedicated = [isMedicated; val_medicated];

        % both antidepressant=0 or antianxiety=0
        val_unmedicated = double(allData{v}.redcap_info.antidepressant==0 & allData{v}.redcap_info.antianxiety==0);
        idx_nan = (isnan(allData{v}.redcap_info.antidepressant) | isnan(allData{v}.redcap_info.antianxiety)); % either cannot be nan
        val_unmedicated(idx_nan) = NaN;
        isUnmedicated = [isUnmedicated; val_unmedicated];

    else
        isCurrentMDE = [isCurrentMDE; zeros(nSub,1)];
        isPastMDE = [isPastMDE; zeros(nSub,1)];
        isMDE = [isMDE; zeros(nSub,1)];

        isRecurrent = [isRecurrent; zeros(nSub,1)];
        isSingle = [isSingle; zeros(nSub,1)];

        isAntidepressant = [isAntidepressant; zeros(nSub,1)];
        isAntianxiety = [isAntianxiety; zeros(nSub,1)];

        isMedicated = [isMedicated; zeros(nSub,1)];
        isUnmedicated = [isUnmedicated; zeros(nSub,1)];
        
    end

    demo = [demo;
        [allData{v}.demographics.age,...
        allData{v}.demographics.gender==1,...
        allData{v}.demographics.education]];

    
    

    % dummy_group
    if v==1
        dummy_group = [dummy_group; ones(nSub,1)];
    elseif v==2
        dummy_group = [dummy_group; ones(nSub,1)*-1];
    end

    % parameter
    temp_param = [allData{v}.model_learning{1}.parameter(:,1),... % learning rate
        allData{v}.model_learning{1}.parameter(:,2),... % rewSen
        [nanmean(allData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)],... % baseline mood
        allData{v}.model_happiness_raw{1}.parameter(:,end-2),... % ev
        allData{v}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe


    all_param = [all_param;temp_param];

    
    % behavior
    temp_behavior = [nanmean(allData{v}.behavior.choice_pGood_average,2),... % p(good)
        nanmean(allData{v}.behavior.happiness_mean,2)]; % mean happiness

    all_behavior = [all_behavior; temp_behavior];


end

% replace NAN with zero for isCurrentMDE and isPastMDE
idx_nan = (isMDE==1 & isnan(isCurrentMDE));
isCurrentMDE(idx_nan) = 0;

idx_nan = (isMDE==1 & isnan(isPastMDE));
isPastMDE(idx_nan) = 0;



% converting dummy to 1 or -1
isCurrentMDE = isCurrentMDE*2-1;
isPastMDE = isPastMDE*2-1;
isMDE = isMDE*2-1;

isRecurrent = isRecurrent*2-1;
isSingle = isSingle*2-1;

isAntidepressant = isAntidepressant*2-1;
isAntianxiety = isAntianxiety*2-1;

isMedicated = isMedicated*2-1;
isUnmedicated = isUnmedicated*2-1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% regresssion: y ~ factor_score + dummy %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% yData = all_param(:,1); % learning rate
yData = all_param(:,2); % rewSen
% yData = all_param(:,3); % baseline mood
% yData = all_param(:,4); % ev
% yData = all_param(:,5); % rpe

pca_data = factor_score.pca.none;
% pca_data = factor_score.efa.oblimin;


pc1 = pca_data(:,1);
pc2 = pca_data(:,2);

pc3 = pca_data(:,3);


% anhedonia - anxiety
% pc2 = survey_total(:,2)-survey_total(:,3);




%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% gender group %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%
% idx_group = (demo(:,2)==1); % female
% % idx_group = (demo(:,2)==0); % male
% 
% %%%%% select data %%%%%
% yData = yData(idx_group);
% pc1 = pc1(idx_group);
% pc2 = pc2(idx_group);
% 
% depression_group = dummy_group;
% depression_group = depression_group(idx_group);
% 
% demo_subgroup = demo(idx_group,:);
% 
% 
% 
% 
% %%%%% pc1, pc2 %%%%%
% % pc1_residual
% [reg_beta,dev,stats] = glmfit(depression_group, pc1);
% yval = glmval(reg_beta, depression_group, 'identity');
% pc1_residual = pc1 - yval;
% 
% % pc2_residual
% [reg_beta,dev,stats] = glmfit(depression_group, pc2);
% yval = glmval(reg_beta, depression_group, 'identity');
% pc2_residual = pc2 - yval;
% 
% 
% % standardization
% xData = [pc1, pc2,...
%     pc1_residual, pc2_residual];
% xData = [xData, demo_subgroup];
% 
% 
% % zscored pc, demo
% nSub = size(xData,1);
% xData = (xData - repmat(nanmean(xData,1),nSub,1)) ./ repmat(nanstd(xData,0,1),nSub,1);
% 
% 
% % mean-center dummies:
% % 1) let the constant as the averaged effect across subjects
% % 2) let main effect of PC1 and PC2 as the averaged effects across subjects
% % in a interaction model
% xData = [xData, depression_group-repmat(nanmean(depression_group,1), nSub, 1)];
% 
% 
% % regression
% tbl = array2table(...
%     [yData, xData],...
%     'VariableNames',...
%     {'yData',...
%     'pc1', 'pc2',...
%     'pc1_residual', 'pc2_residual',...
%     'age', 'gender', 'education',...
%     'dummy_group'});
% 
% 
% 
% %%%%% main analysis on pc, including dummy_group (MDD or control)
% model_dummy = fitlm(tbl, 'yData ~ dummy_group + age + education')
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + dummy_group + age + education')
% 
% 
% % model comparison
% LR = 2*(model_dummy_pcresidual.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
% df = model_dummy_pcresidual.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
% pval = 1 - chi2cdf(LR, df)









%%%%%%%%%%%%%%%%%%%%%%%
%%%%% 2 PC/factor %%%%%
%%%%%%%%%%%%%%%%%%%%%%%
%%%%% pc1, pc2 %%%%%
% pc1_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc1);
yval = glmval(reg_beta, dummy_group, 'identity');
pc1_residual = pc1 - yval;

% pc2_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc2);
yval = glmval(reg_beta, dummy_group, 'identity');
pc2_residual = pc2 - yval;


%%%%% pc1, pc2+pc3 %%%%%%
% % pc1, pc2+pc3
% % pc1_residual
% [reg_beta,dev,stats] = glmfit(dummy_group, pc1);
% yval = glmval(reg_beta, dummy_group, 'identity');
% pc1_residual = pc1 - yval;
% 
% % pc2+pc3_residual
% pc2 = pc2 + pc3;
% [reg_beta,dev,stats] = glmfit(dummy_group, pc2);
% yval = glmval(reg_beta, dummy_group, 'identity');
% pc2_residual = pc2 - yval;




%%%%% remove isCurrentMDE and isPastMDE %%%%%
% regressor_out = [isCurrentMDE, isPastMDE];
% % pc1_residual
% [reg_beta,dev,stats] = glmfit(regressor_out, pc1);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc1_residual = pc1 - yval;
% 
% % pc2_residual
% [reg_beta,dev,stats] = glmfit(regressor_out, pc2);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc2_residual = pc2 - yval;


%%%%% remove isMedicated and isUnmedicated %%%%%
% regressor_out = [isMedicated, isUnmedicated];
% % pc1_residual
% [reg_beta,dev,stats] = glmfit(regressor_out, pc1);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc1_residual = pc1 - yval;
% 
% % pc2_residual
% [reg_beta,dev,stats] = glmfit(regressor_out, pc2);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc2_residual = pc2 - yval;



%%%%% remove isRecurrent and isSingle %%%%%
% regressor_out = [isRecurrent, isSingle];
% % pc1_residual
% [reg_beta,dev,stats] = glmfit(regressor_out, pc1);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc1_residual = pc1 - yval;
% 
% % pc2_residual
% [reg_beta,dev,stats] = glmfit(regressor_out, pc2);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc2_residual = pc2 - yval;



% standardization
demo_scid = [isCurrentMDE, isPastMDE, isMDE,...
    isRecurrent, isSingle,...
    isAntidepressant, isAntianxiety, isMedicated, isUnmedicated];

xData = [pc1, pc2,...
    pc1_residual, pc2_residual];
xData = [xData, demo];


% zscored pc, demo
nSub = size(xData,1);
xData = (xData - repmat(nanmean(xData,1),nSub,1)) ./ repmat(nanstd(xData,0,1),nSub,1);


% mean-center dummies:
% 1) let the constant as the averaged effect across subjects
% 2) let main effect of PC1 and PC2 as the averaged effects across subjects
% in a interaction model
xData = [xData, dummy_group-repmat(nanmean(dummy_group,1), nSub, 1)];
xData = [xData, demo_scid-repmat(nanmean(demo_scid,1), nSub, 1)];


% regression
tbl = array2table(...
    [yData, xData],...
    'VariableNames',...
    {'yData',...
    'pc1', 'pc2',...
    'pc1_residual', 'pc2_residual',...
    'age', 'gender', 'education',...
    'dummy_group',...
    'isCurrentMDE', 'isPastMDE', 'isMDE',...
    'isRecurrent', 'isSingle',...
    'isAntidepressant', 'isAntianxiety', 'isMedicated', 'isUnmedicated'});



%%%%% main analysis on pc, including dummy_group (MDD or control)
model_dummy = fitlm(tbl, 'yData ~ dummy_group + age + gender + education')
model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + dummy_group + age + gender + education')


% model comparison
LR = 2*(model_dummy_pcresidual.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
df = model_dummy_pcresidual.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
pval = 1 - chi2cdf(LR, df)


% regressor beta
% f1, f2, mdd_dummy
idx_reg = [2,3,7];

reg_beta = model_dummy_pcresidual.Coefficients.Estimate(idx_reg);
reg_se = model_dummy_pcresidual.Coefficients.SE(idx_reg);
reg_pval = model_dummy_pcresidual.Coefficients.pValue(idx_reg);

zval_diff = (reg_beta(1)-reg_beta(2))./sqrt(reg_se(1)^2+reg_se(2)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_12_pval = [1,2,pval_diff]


clear result_summary
result_summary.beta = reg_beta;
result_summary.se = reg_se;
result_summary.p = reg_pval;
result_summary.pval_diff = [comp_12_pval];


% AIC
model_dummy = fitlm(tbl, 'yData ~ dummy_group + age + gender + education');
model_pc1 = fitlm(tbl, 'yData ~ pc1 + dummy_group + age + gender + education');
model_pc2 = fitlm(tbl, 'yData ~ pc2 + dummy_group + age + gender + education');
model_pc1_pc2 = fitlm(tbl, 'yData ~ pc1 + pc2 + dummy_group + age + gender + education');

m1 = model_pc1.ModelCriterion.AIC;
m2 = model_pc2.ModelCriterion.AIC;
m12 = model_pc1_pc2.ModelCriterion.AIC;
m0 = model_dummy.ModelCriterion.AIC;
fprintf('m0 = %.2f\n', m0);
fprintf('m1 = %.2f\n', m1);
fprintf('m2 = %.2f\n', m2);
fprintf('m12 = %.2f\n', m12);

[m0;m1;m2;m12]-m1
[m0;m1;m2;m12]-m2








%%%%% including dummy of clinical status %%%%%%
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + isCurrentMDE + isPastMDE + age + gender + education')
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual*isCurrentMDE + pc2_residual*isCurrentMDE + pc1_residual*isPastMDE + pc2_residual*isPastMDE + age + gender + education')

% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + isMedicated + isUnmedicated + age + gender + education')
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual*isMedicated + pc2_residual*isMedicated + pc1_residual*isUnmedicated + pc2_residual*isUnmedicated + age + gender + education')

% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + isRecurrent + isSingle + age + gender + education')
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual*isRecurrent + pc2_residual*isRecurrent + pc1_residual*isSingle + pc2_residual*isSingle + age + gender + education')

% f1, f2, dummy_1, dummy_2
% idx_reg = [2,3,7,8];

% % f1, f2, dummy_1, dummy_2, f1*dummy_1, f2*dummy_1, f1*dummy_2, f2*dummy_2,
idx_reg = [2,3,7,8,9,10,11,12];

reg_beta = model_dummy_pcresidual.Coefficients.Estimate(idx_reg);
reg_se = model_dummy_pcresidual.Coefficients.SE(idx_reg);
reg_pval = model_dummy_pcresidual.Coefficients.pValue(idx_reg);

zval_diff = (reg_beta(1)-reg_beta(2))./sqrt(reg_se(1)^2+reg_se(2)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_12_pval = [1,2,pval_diff]

% zval_diff = (reg_beta(3)-reg_beta(4))./sqrt(reg_se(3)^2+reg_se(4)^2);
% if zval_diff>0
%     pval_diff = 1-cdf('normal',zval_diff,0,1);
% else
%     pval_diff = cdf('normal',zval_diff,0,1);
% end
% comp_34_pval = [3,4,pval_diff]


clear result_summary
result_summary.beta = reg_beta;
result_summary.se = reg_se;
result_summary.p = reg_pval;
result_summary.pval_diff = [comp_12_pval];











%%%%%%%%%%%%%%%%%%%%%%%
%%%%% 3 PC/factor %%%%%
%%%%%%%%%%%%%%%%%%%%%%%
% pc1_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc1);
yval = glmval(reg_beta, dummy_group, 'identity');
pc1_residual = pc1 - yval;

% pc2_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc2);
yval = glmval(reg_beta, dummy_group, 'identity');
pc2_residual = pc2 - yval;

% pc3_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc3);
yval = glmval(reg_beta, dummy_group, 'identity');
pc3_residual = pc3 - yval;





% standardization
xData = [pc1, pc2, pc3,...
    pc1_residual, pc2_residual, pc3_residual,...
    demo];
nSub = size(xData,1);
xData = (xData - repmat(nanmean(xData,1),nSub,1)) ./ repmat(nanstd(xData,0,1),nSub,1);

% mean-center dummy
xData = [xData, dummy_group - nanmean(dummy_group,1)];

% regression
tbl = array2table(...
    [yData, xData],...
    'VariableNames',...
    {'yData',...
    'pc1', 'pc2', 'pc3',...
    'pc1_residual', 'pc2_residual', 'pc3_residual',...
    'age', 'gender', 'education',...
    'dummy_group'});

model_dummy = fitlm(tbl, 'yData ~ dummy_group + age + gender + education')
model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + pc3_residual + dummy_group + age + gender + education')

% % model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + dummy_group + age + gender + education')
% 
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1 + pc2 + pc3 + age + gender + education')


% model comparison
LR = 2*(model_dummy_pcresidual.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
df = model_dummy_pcresidual.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
pval = 1 - chi2cdf(LR, df)



model_dummy_2pc = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + dummy_group + age + gender + education')
% model_dummy_2pc = fitlm(tbl, 'yData ~ pc1_residual + pc3_residual + dummy_group + age + gender + education')

LR = 2*(model_dummy_pcresidual.LogLikelihood - model_dummy_2pc.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
df = model_dummy_pcresidual.NumEstimatedCoefficients - model_dummy_2pc.NumEstimatedCoefficients
pval = 1 - chi2cdf(LR, df)
% 
% 
% % model_dummy_pc2 = fitlm(tbl, 'yData ~ pc2_residual + dummy_group + age + gender + education')
% % LR = 2*(model_dummy_pc2.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
% % df = model_dummy_pc2.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
% % pval = 1 - chi2cdf(LR, df)
% % 
% % model_dummy_pc3 = fitlm(tbl, 'yData ~ pc3_residual + dummy_group + age + gender + education')
% % LR = 2*(model_dummy_pc3.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
% % df = model_dummy_pc3.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
% % pval = 1 - chi2cdf(LR, df)
% 
% 
% 

% regressor beta
% f1, f2, f3, mdd_dummy
idx_reg = [2,3,4,8];
reg_beta = model_dummy_pcresidual.Coefficients.Estimate(idx_reg);
reg_se = model_dummy_pcresidual.Coefficients.SE(idx_reg);
reg_pval = model_dummy_pcresidual.Coefficients.pValue(idx_reg);

zval_diff = (reg_beta(1)-reg_beta(2))./sqrt(reg_se(1)^2+reg_se(2)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_12_pval = [1,2,pval_diff]


zval_diff = (reg_beta(1)-reg_beta(3))./sqrt(reg_se(1)^2+reg_se(3)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_13_pval = [1,3,pval_diff]


zval_diff = (reg_beta(2)-reg_beta(3))./sqrt(reg_se(2)^2+reg_se(3)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_23_pval = [2,3,pval_diff]

clear result_summary
result_summary.beta = reg_beta;
result_summary.se = reg_se;
result_summary.p = reg_pval;
result_summary.pval_diff = [comp_12_pval;comp_13_pval;comp_23_pval];














%%%%% figure: bar %%%%%
% yrange = [-6,3];
% list_ytick = [-6:3:3];



yrange = [-8,4];
list_ytick = [-8:4:4];


% yrange = [-8,8];
% list_ytick = [-8:4:8];


% yrange = [-8,6];
% list_ytick = [-8:4:4];
% 
% yrange = [-10,5];
% list_ytick = [-10:5:5];

% yrange = [-10,10];
% list_ytick = [-10:5:10];

% yrange = [-15,10];
% list_ytick = [-15:5:10];

% yrange = [-0.2,0.2];
% list_ytick = [-0.2:0.1:0.2];



clear h_data
yscale = max(yrange)-min(yrange);

list_color = {
    [0.8320, 0.3672, 0]
    [0, 0.4453, 0.6953];
    [1,1,1];
    };

% list_color = {
%     [0.8320, 0.3672, 0]
%     [0, 0.4453, 0.6953];
%     [1,1,1];
%     [1,1,1];
%     };

% list_color = {
%     [0.8320, 0.3672, 0]
%     [0, 0.4453, 0.6953];
%     [1,1,1];
%     [1,1,1];
%     [1,1,1];
%     [1,1,1];
%     [1,1,1];
%     [1,1,1];
%     };




% list_color = {
%     [0.8320, 0.3672, 0]
%     [0, 0.4453, 0.6953];
%     [0.0000, 0.6196, 0.4510];
%     [1,1,1];
%     };




% list_color = {
%     [0.8,0.2,0.2];
%     [0.8,0.2,0.2];
%     [0.8,0.2,0.2];
%     [0.8,0.2,0.2];
%     [1,1,1];
%     };
% 
% list_color = {
%     [0.8320, 0.3672, 0]
%     [0, 0.4453, 0.6953];
%     [0.0000, 0.6196, 0.4510];
%     };


nReg = numel(result_summary.beta);

figure;
fg = fig_setting_default();

if nReg==3
    fg.pp(3) = fg.pp(3)*1.2;
elseif nReg==4
    % fg.pp(3) = fg.pp(3)*1.2;
    fg.pp(3) = fg.pp(3)*1.3;
elseif nReg==5
    fg.pp(3) = fg.pp(3)*1.5;
elseif nReg==6
    fg.pp(3) = fg.pp(3)*2;
elseif nReg==8
    fg.pp(3) = fg.pp(3)*2.8;
end
fg.pp(4) = fg.pp(4)*1.2;

set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on
% plot([0.5,3.5],[0,0],...
%     'linestyle', '--',...
%     'linewidth', 2,...
%     'color', [0.5,0.5,0.5]);
for i = 1:nReg

    xData = i;
    yData = result_summary.beta(i);
    yData_sem = result_summary.se(i);
    yData_pval = result_summary.p(i);

    h = bar(xData, yData,...
        'linewidth', 2,...
        'barwidth', 0.35,...
        'facecolor', list_color{i},...
        'edgecolor', 'k');

    errorbar(xData, yData, yData_sem,...
        'linestyle', 'none',...
        'linewidth', 2,...
        'color', 'k',...
        'CapSize',16);


    pval = yData_pval;
    if pval<0.05
        if pval<0.001
            % text_pval = 'P<.001';
            text_pval = 'P<0.001';
        elseif pval<0.01
            text_pval = sprintf('P=%.3f',pval);
            % text_pval(3) = [];
        else
            text_pval = sprintf('P=%.2f',pval);
            % text_pval = sprintf('P=%.3f',pval);
            % text_pval(3) = [];
        end
        xpos = xData;

        if yData<0
            ypos = yData - yData_sem - yscale*0.05;
        elseif yData>0
            ypos = yData + yData_sem + yscale*0.05;
        end
        text(xpos, ypos, text_pval,...
            'fontsize',24,...
            'horizontalalignment', 'center',...
            'verticalalignment', 'middle',...
            'color', 'k');
    end


end

idx_sig = 0;
for i = 1:size(result_summary.pval_diff,1)

    pval_diff = result_summary.pval_diff(i,3);
    if pval_diff<0.05
        idx_sig = idx_sig + 1;
        if pval_diff<0.001
            % text_pval = 'P<.001';
            text_pval = 'P<0.001';
        elseif pval_diff<0.01
            text_pval = sprintf('P=%.3f',pval_diff);
            % text_pval(3) = [];
        else
            text_pval = sprintf('P=%.2f',pval_diff);
            % text_pval(3) = [];
        end
        xpos = result_summary.pval_diff(i,[1,2]);
        ypos = max(max(result_summary.beta(xpos)+result_summary.se(xpos)),0)*[1,1] + yscale*(0.09*range(xpos));
        plot(xpos,ypos,...
            'linestyle', '-',...
            'linewidth', 4,...
            'color', 'k');
        text(mean(xpos), mean(ypos), text_pval,...
            'fontsize',24,...
            'horizontalalignment', 'center',...
            'verticalalignment', 'bottom',...
            'color', 'k');

    end
end

hold off
if nReg==3
    set(gca,'fontsize',28,'linewidth',2);
    xlabel(sprintf('\n\n'),'fontsize',28);
else
    set(gca,'fontsize',26,'linewidth',2);
    xlabel(sprintf('\n\n'),'fontsize',26);
end
ylabel('Regression coefficient');

xlim([0.5,nReg+0.5]);

ylim(yrange);
set(gca,'YTick',list_ytick);

set(gca,'XTick',[1:nReg],'XTickLabel',{});


switch dataset_name
    case {'match'}
        % text_xticklabel = {sprintf('General\ndepression\ndimension'),...
        %     sprintf('Motivation-anxiety\ncontrast\ndimension'),...
        %     sprintf('MDE\ndiagnosis')};

        text_xticklabel = {sprintf('General\ndepression\ndimension'),...
            sprintf('Motivation-anxiety\ncontrast\ndimension'),...
            sprintf('MDD\ndiagnosis')};

    case {'nonmatch'}
        text_xticklabel = {sprintf('General\ndepression\ndimension'),...
            sprintf('Motivation-anxiety\ncontrast\ndimension'),...
            sprintf('Depression\ngroup')};
end




% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('F1'),...
%             sprintf('F2'),...
%             sprintf('F3'),...
%             sprintf('MDE\ndiagnosis')};
% end


% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('PC1'),...
%             sprintf('PC2'),...
%             sprintf('PC3'),...
%             sprintf('MDE\ndiagnosis')};
% end


% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('PC1'),...
%             sprintf('PC2+PC3'),...
%             sprintf('MDD\ndiagnosis')};
% end




% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('General\ndepression\ndimension'),...
%             sprintf('Motivation-anxiety\ncontrast\ndimension'),...
%             sprintf('Current\nMDE'),...
%             sprintf('Remitted\nMDE')};
% end

% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('General\ndepression\ndimension\n(PC1)'),...
%             sprintf('Motivation-anxiety\ncontrast\ndimension\n(PC2)'),...
%             sprintf('Current\nMDE'),...
%             sprintf('Remitted\nMDE'),...
%             sprintf('Current\nMDE\nX\nPC1'),...
%             sprintf('Current\nMDE\nX\nPC2'),...
%             sprintf('Remitted\nMDE\nX\nPC1'),...
%             sprintf('Remitted\nMDE\nX\nPC2')};
% end


% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('General\ndepression\ndimension'),...
%             sprintf('Motivation-anxiety\ncontrast\ndimension'),...
%             sprintf('Medicated\nMDE'),...
%             sprintf('Unmedicated\nMDE')};
% end


% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('General\ndepression\ndimension\n(PC1)'),...
%             sprintf('Motivation-anxiety\ncontrast\ndimension\n(PC2)'),...
%             sprintf('Medicated\nMDE'),...
%             sprintf('Unmedicated\nMDE'),...
%             sprintf('Medicated\nMDE\nX\nPC1'),...
%             sprintf('Medicated\nMDE\nX\nPC2'),...
%             sprintf('Unmedicated\nMDE\nX\nPC1'),...
%             sprintf('Unmedicated\nMDE\nX\nPC2')};
% end


% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('General\ndepression\ndimension'),...
%             sprintf('Motivation-anxiety\ncontrast\ndimension'),...
%             sprintf('Recurrent\nMDE'),...
%             sprintf('Single-episode\nMDE')};
% end

% 
% switch dataset_name
%     case {'match'}
%         text_xticklabel = {sprintf('General\ndepression\ndimension\n(PC1)'),...
%             sprintf('Motivation-anxiety\ncontrast\ndimension\n(PC2)'),...
%             sprintf('Recurrent\nMDE'),...
%             sprintf('Single-episode\nMDE'),...
%             sprintf('Recurrent\nMDE\nX\nPC1'),...
%             sprintf('Recurrent\nMDE\nX\nPC2'),...
%             sprintf('Single-episode\nMDE\nX\nPC1'),...
%             sprintf('Single-episode\nMDE\nX\nPC2')};
% end



list_xShift = [-0.1, 0, 0.1];
for i = 1:nReg
    
    xpos = i;
    ypos = min(yrange) - (max(yrange)-min(yrange))*0.02;
    if nReg==6
        xticklabel_size = 20;
    elseif nReg==8
        xticklabel_size = 20;
    elseif nReg==4
        xticklabel_size = 20;
        % xticklabel_size = 28;
    elseif nReg==3
        xpos = i + list_xShift(i);
        xticklabel_size = 28;
        % xticklabel_size = 20;
    end
    text(xpos, ypos, text_xticklabel{i},...
        'fontsize', xticklabel_size,...
        'HorizontalAlignment', 'Center',...
        'VerticalAlignment', 'top');
end

% output figure
% fig_file = fullfile(dirFig, sprintf('%s_reg_mood_pca_acrossSubject', dataset_name));
fig_file = fullfile(dirFig, sprintf('%s_reg_learning_pca_acrossSubject', dataset_name));
print(fig_file, '-dpdf');









%%%%% compared between subgroups %%%%%
% x1 = pc1(isRecurrent==1);

% x2 = pc1(isSingle==1);
% [mean(x1), mean(x2)]
% ranksum(x1,x2)

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%





%%%%% based on scid %%%%%
% idx_select = ~isnan(isCurrentMDD) & ~isnan(isPastMDD);
% 
% pc1 = pc1(idx_select);
% pc2 = pc2(idx_select);
% pc3 = pc3(idx_select);
% 
% yData = yData(idx_select,:);
% dummy_group = dummy_group(idx_select);
% demo = demo(idx_select,:);
% 
% isCurrentMDD = isCurrentMDD(idx_select);
% isPastMDD = isPastMDD(idx_select);
% isMDD = isMDD(idx_select);
% isRecurrent = isRecurrent(idx_select);
% isAntidepressant = isAntidepressant(idx_select);
% isAntianxiety = isAntianxiety(idx_select);
% 
% survey_total = survey_total(idx_select,:);
% 
% 
% % compare questionnaire
% survey_noMDD = survey_total(isMDD==0,:);
% survey_currentMDD = survey_total(isCurrentMDD==1,:);
% survey_pastMDD = survey_total(isPastMDD==1,:);
% 
% % x1 = survey_currentMDD;
% % x2 = survey_pastMDD;
% 
% % x1 = survey_pastMDD;
% % x2 = survey_noMDD;
% 
% x1 = survey_currentMDD;
% x2 = survey_noMDD;
% pval_all = NaN(4,1);
% for i = 1:4
%     pval_all(i) = ranksum(x1(:,i),x2(:,i));
% end
% 
% [mean(x1)', mean(x2)', pval_all]
% 
% 
% pca_data = [pc1,pc2,pc3];
% pc_noMDD = pca_data(isMDD==0,:);
% pc_currentMDD = pca_data(isCurrentMDD==1,:);
% pc_pastMDD = pca_data(isPastMDD==1,:);
% 
% % x1 = pc_currentMDD;
% % x2 = pc_pastMDD;
% 
% % x1 = pc_pastMDD;
% % x2 = pc_noMDD;
% 
% x1 = pc_currentMDD;
% x2 = pc_noMDD;
% pval_all = NaN(3,1);
% for i = 1:3
%     pval_all(i) = ranksum(x1(:,i),x2(:,i));
% end
% 
% [mean(x1)', mean(x2)', pval_all]


%%%%%%%%%%%%%%%%%%%%%%%%%




%%%%% questionnaire %%%%%
% depression = survey_total(:,1);
% anhedonia = survey_total(:,2);
% anxiety = survey_total(:,3);
% apathy = survey_total(:,4);
% 
% % dummy_group_residual
% [reg_beta,dev,stats] = glmfit([depression, anhedonia, anxiety, apathy], dummy_group);
% yval = glmval(reg_beta, [depression, anhedonia, anxiety, apathy], 'identity');
% dummy_group_residual = dummy_group - yval;
% 
% % depression_residual
% [reg_beta,dev,stats] = glmfit(dummy_group, depression);
% yval = glmval(reg_beta, dummy_group, 'identity');
% depression_residual = depression - yval;
% 
% % anhedonia_residual
% [reg_beta,dev,stats] = glmfit(dummy_group, anhedonia);
% yval = glmval(reg_beta, dummy_group, 'identity');
% anhedonia_residual = anhedonia - yval;
% 
% % anxiety_residual
% [reg_beta,dev,stats] = glmfit(dummy_group, anxiety);
% yval = glmval(reg_beta, dummy_group, 'identity');
% anxiety_residual = anxiety - yval;
% 
% % apathy_residual
% [reg_beta,dev,stats] = glmfit(dummy_group, apathy);
% yval = glmval(reg_beta, dummy_group, 'identity');
% apathy_residual = apathy - yval;
% 
% % standardization
% xData = [depression, anhedonia, anxiety, apathy,...
%     depression_residual, anhedonia_residual, anxiety_residual, apathy_residual,...
%     dummy_group, dummy_group_residual, demo];
% nSub = size(xData,1);
% xData = (xData - repmat(nanmean(xData,1),nSub,1)) ./ repmat(nanstd(xData,0,1),nSub,1);
% 
% 
% % regression
% tbl = array2table(...
%     [yData, xData,...
%     isCurrentMDD, isPastMDD, isMDD, isRecurrent, isAntidepressant, isAntianxiety],...
%     'VariableNames',...
%     {'yData',...
%     'depression', 'anhedonia', 'anxiety', 'apathy',...
%     'depression_residual', 'anhedonia_residual', 'anxiety_residual', 'apathy_residual',...
%     'dummy_group', 'dummy_group_residual',...
%     'age', 'gender', 'education',...
%     'isCurrentMDD', 'isPastMDD', 'isMDD', 'isRecurrent', 'isAntidepressant', 'isAntianxiety'});
% 
% 
% model_dummy = fitlm(tbl, 'yData ~ dummy_group + age + gender + education')
% model_dummy_pcresidual = fitlm(tbl, 'yData ~ depression_residual + anhedonia_residual + anxiety_residual + apathy_residual + dummy_group + age + gender + education')
% 
% % model_dummy_pcresidual = fitlm(tbl, 'yData ~ depression + anhedonia + anxiety + apathy + dummy_group + age + gender + education')
% 
% 
% % model comparison
% LR = 2*(model_dummy_pcresidual.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
% df = model_dummy_pcresidual.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
% pval = 1 - chi2cdf(LR, df)
% 
% 
% % regressor beta
% % depression, anhedonia, anxiety, apathy, mdd_dummy
% reg_beta = model_dummy_pcresidual.Coefficients.Estimate(2:6);
% reg_se = model_dummy_pcresidual.Coefficients.SE(2:6);
% reg_pval = model_dummy_pcresidual.Coefficients.pValue(2:6);
% 
% clear result_summary
% result_summary.beta = reg_beta;
% result_summary.se = reg_se;
% result_summary.p = reg_pval;
% result_summary.pval_diff = [];







%%%%% pc difference %%%%%
% dummy group
% % x1 = pc1(dummy_group==1);
% % x2 = pc1(dummy_group==0);
% x1 = pc2(dummy_group==1);
% x2 = pc2(dummy_group==0);
% 
% [mean(x1), mean(x2)]
% ranksum(x1,x2)
% 
% figure;
% hold on
% idx_select = (dummy_group==1);
% plot(pc1(idx_select), pc2(idx_select),'r^');
% idx_select = (dummy_group==0);
% plot(pc1(idx_select), pc2(idx_select),'ko');
% hold off



% mdd
% x1 = pc1(isCurrentMDD==1);
% x2 = pc1(isPastMDD==1);
% x3 = pc1(isCurrentMDD==0 & isPastMDD==0);
% [mean(x1), mean(x2), mean(x3)]
% 
% ranksum(x1,x2)
% ranksum(x1,x3)

% medication
% x1 = pc1(isMedicated==1);
% x2 = pc1(isUnmedicated==1);
% x3 = pc1(isMDD==0);
% [mean(x1), mean(x2), mean(x3)]
% 
% ranksum(x1,x2)
% ranksum(x1,x3)

% % recurrent vs single
% x1 = pc1(isRecurrent==1);
% x2 = pc1(isSingle==1);
% x3 = pc1(isMDD==0);
% [mean(x1), mean(x2), mean(x3)]
% 
% ranksum(x1,x2)
% ranksum(x1,x3)

% isAntidepressant
% x1 = pc1(isAntidepressant==1);
% x2 = pc1(isAntidepressant==0);
% % x1 = pc2(isAntidepressant==1);
% % x2 = pc2(isAntidepressant==0);
% 
% % x1 = pc1(isMDD==1 & isAntidepressant==1);
% % x2 = pc1(isMDD==1 & isAntidepressant==0);
% % x1 = pc2(isMDD==1 & isAntidepressant==1);
% % x2 = pc2(isMDD==1 & isAntidepressant==0);
% [mean(x1), mean(x2)]
% 
% ranksum(x1,x2)
% 
% % [beta, dev, stats] = glmfit([dummy_group, isAntidepressant, isAntianxiety, demo], pc1);
% [beta, dev, stats] = glmfit([dummy_group, isAntidepressant, isAntianxiety, demo], pc2);
% [stats.beta, stats.p]












%% fig 3 & 4: monthly longitudinal analysis (m2-m6)
v = 3;

%%%%% get pc score %%%%%
nSub = size(longitudinalData{v}.questionnaire.PHQ_total,1);

nSurvey_total = 0;
surveyData = [];


nSurvey_max = list_version{v,5};
nSurvey_total = nSurvey_total + nSurvey_max;

for i = 1:nSurvey_max

    temp_surveyData = [longitudinalData{v}.questionnaire.PHQ_item(:,:,i),...
        longitudinalData{v}.questionnaire.MASQ_anhedonic_depression_item(:,:,i),...
        longitudinalData{v}.questionnaire.GAD_item(:,:,i),...
        longitudinalData{v}.questionnaire.AMI_behavioral_item(:,:,i)];

    surveyData = [surveyData; temp_surveyData];

end

surveyData_total = [];
for i = 1:nSurvey_max

    temp_surveyData = [longitudinalData{v}.questionnaire.PHQ_total(:,i),...
        longitudinalData{v}.questionnaire.MASQ_anhedonic_depression(:,i),...
        longitudinalData{v}.questionnaire.GAD_total(:,i),...
        longitudinalData{v}.questionnaire.AMI_behavioral(:,i)];

    surveyData_total = [surveyData_total; temp_surveyData];

end





%%%%% factor scores %%%%%
list_method = {'efa', 'pca'};
nMethod = numel(list_method);

list_rotation = {'none','oblimin'};
nRotation = numel(list_rotation);

factor_score.efa.none = [];
factor_score.efa.oblimin = [];
factor_score.pca.none = [];
factor_score.pca.oblimin = [];

for idx_method = 1:nMethod

    % method_name
    method_name = list_method{idx_method};

    for idx_rotation = 1:nRotation

        % rotation_type
        rotation_type = list_rotation{idx_rotation};

        data_score = longitudinalData{v}.factor_score.(method_name).(rotation_type);
        nFactor = size(data_score, 2);

        temp_score = [];
        for i = 1:nFactor

            current_score = data_score(:,i,:);
            current_score = current_score(:);
            temp_score = [temp_score, current_score];

        end

        % mergeData
        factor_score.(method_name).(rotation_type) = [...
            factor_score.(method_name).(rotation_type);
            temp_score];

    end
end


% data
list_block = list_version{v, 2};

% mood
param_mood = longitudinalData{v}.model_happiness_raw{1}.parameter(:,1+list_block);

% rewSen
param_rewSen = longitudinalData{v}.model_learning{2}.parameter(:,1+list_block);


%%%%% average item score %%%%%
survey_mean = [];
for i = 1:nSurvey_max
    survey_mean = [survey_mean;
        [mean(allData{v}.questionnaire.PHQ_item(:,:,i),2),...
        mean(allData{v}.questionnaire.MASQ_anhedonic_depression_item(:,:,i),2),...
        mean(allData{v}.questionnaire.GAD_item(:,:,i),2),...
        mean(allData{v}.questionnaire.AMI_behavioral_item(:,:,i),2)]];
end
anhedonia_minus_anxiety = survey_mean(:,2)-survey_mean(:,3);
apathy_minus_anxiety = survey_mean(:,4)-survey_mean(:,3);




%%%%% if add dense sampling together %%%%%
% for idx_method = 1:nMethod
% 
%     % method_name
%     method_name = list_method{idx_method};
% 
%     for idx_rotation = 1:nRotation
% 
%         % rotation_type
%         rotation_type = list_rotation{idx_rotation};
% 
%         data_score = longitudinalData{1}.factor_score.(method_name).(rotation_type);
%         data_score = nanmean(data_score,3);
% 
%         % mergeData
%         factor_score.(method_name).(rotation_type) = [data_score;...
%             factor_score.(method_name).(rotation_type)]; % put as time 1
% 
%     end
% end
% 
% 
% list_block = list_version{1, 2};
% param_mood_dense = nanmean(longitudinalData{1}.model_happiness_raw{1}.parameter(:,1+list_block),2);
% param_rewSen_dense = longitudinalData{1}.model_learning{1}.parameter(:,2);
% 
% param_mood = [param_mood_dense, param_mood];
% param_rewSen = [param_rewSen_dense, param_rewSen];
% 
% % survey_total
% survey_dense = [nanmean(longitudinalData{1}.questionnaire.PHQ_total,2),...
%         nanmean(longitudinalData{1}.questionnaire.MASQ_anhedonic_depression,2),...
%         nanmean(longitudinalData{1}.questionnaire.GAD_total,2),...
%         nanmean(longitudinalData{1}.questionnaire.AMI_behavioral,2)];
% surveyData_total = [survey_dense;surveyData_total];
% 
% 
% % temporary
% anhedonia_minus_anxiety = [NaN(size(param_mood,1),1); anhedonia_minus_anxiety];
% apathy_minus_anxiety = [NaN(size(param_mood,1),1); apathy_minus_anxiety];

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%








%%%%% select factor score %%%%%
pca_data = factor_score.pca.none;
% pca_data = factor_score.efa.oblimin;


pc1 = pca_data(:,1);
pc2 = pca_data(:,2);
pc3 = pca_data(:,3);

pc1 = reshape(pc1, nSub, []);
pc2 = reshape(pc2, nSub, []);
pc3 = reshape(pc3, nSub, []);



%%%%% combined: mean vs change %%%%
nMonth = size(pc1,2);
list_month = [1:nMonth];

% demo
demo = [
    longitudinalData{v}.demographics.age,...
    double(longitudinalData{v}.demographics.gender==1),...
    longitudinalData{v}.demographics.education];

% scid_info
isCurrentMDE = longitudinalData{v}.scid.mde_current;
isPastMDE = longitudinalData{v}.scid.mde_past;
isMDE = isCurrentMDE + isPastMDE;
isRecurrent = longitudinalData{v}.scid.isRecurrent;
isAntidepressant = longitudinalData{v}.redcap_info.antidepressant;
isAntianxiety = longitudinalData{v}.redcap_info.antianxiety;


clear xData_combined
list_subno_combined= [];
list_monthno_combined = [];
for m = 1:nMonth

    % select months
    idx_month = m;
    % idx_mean = list_month(list_month~=m);
    idx_mean = list_month;

    % organize data
    pc1_mean = nanmean(pc1(:, idx_mean),2);
    pc2_mean = nanmean(pc2(:, idx_mean),2);
    pc3_mean = nanmean(pc3(:, idx_mean),2);
    mood_mean = nanmean(param_mood(:, idx_mean),2);
    rewSen_mean = nanmean(param_rewSen(:, idx_mean),2);


    % residual
    pc1_t = pc1(:, idx_month);
    pc2_t = pc2(:, idx_month);
    pc3_t = pc3(:, idx_month);



    xData = [
        pc1(:,idx_month),...
        pc2(:,idx_month),...
        pc3(:,idx_month),...
        pc1_mean, pc1(:,idx_month)-pc1_mean,...
        pc2_mean, pc2(:,idx_month)-pc2_mean,...
        pc3_mean, pc3(:,idx_month)-pc3_mean,...
        param_mood(:,idx_month), mood_mean, param_mood(:,idx_month)-mood_mean,...
        param_rewSen(:,idx_month), rewSen_mean, param_rewSen(:,idx_month)-rewSen_mean];

    % add demo
    xData = [xData, demo];

    % add scid info
    xData = [xData,...
        isCurrentMDE, isPastMDE, isMDE, isRecurrent,...
        isAntidepressant, isAntianxiety];

    list_subno = [1:size(xData,1)]';
    list_monthno = ones(size(xData,1),1)*m;

    if m==1
        xData_combined = xData;
        list_subno_combined = list_subno;
        list_monthno_combined = list_monthno;
    else
        xData_combined = [xData_combined; xData];
        list_subno_combined = [list_subno_combined; list_subno];
        list_monthno_combined = [list_monthno_combined; list_monthno];
    end

end
xData_combined = [xData_combined, anhedonia_minus_anxiety];
xData_combined = [xData_combined, apathy_minus_anxiety];

xData_combined = [xData_combined, surveyData_total];


% standarization
xData_zscore = (xData_combined - repmat(nanmean(xData_combined,1),size(xData_combined,1),1)) ./ repmat(nanstd(xData_combined,0,1),size(xData_combined,1),1);

% convert to table
tbl = array2table([xData_combined, list_subno_combined, list_monthno_combined],...
    'VariableNames',...
    {'pc1_t',...
    'pc2_t',...
    'pc3_t',...
    'pc1_mean', 'pc1_change',...
    'pc2_mean', 'pc2_change',...
    'pc3_mean', 'pc3_change',...
    'mood_t', 'mood_mean', 'mood_change',...
    'rewSen_t', 'rewSen_mean', 'rewSen_change',...
    'age', 'gender', 'education',...
    'isCurrentMDE', 'isPastMDE', 'isMDE', 'isRecurrent',...
    'isAntidepressant', 'isAntianxiety',...
    'anhedonia_minus_anxiety', 'apathy_minus_anxiety',...
    'depression', 'anhedonia', 'anxiety', 'apathy',...
    'subno', 'monthno'});

tbl_zscore = array2table([xData_zscore, list_subno_combined, list_monthno_combined],...
    'VariableNames',...
    {'pc1_t',...
    'pc2_t',...
    'pc3_t',...
    'pc1_mean', 'pc1_change',...
    'pc2_mean', 'pc2_change',...
    'pc3_mean', 'pc3_change',...
    'mood_t', 'mood_mean', 'mood_change',...
    'rewSen_t', 'rewSen_mean', 'rewSen_change',...
    'age', 'gender', 'education',...
    'isCurrentMDE', 'isPastMDE', 'isMDE', 'isRecurrent',...
    'isAntidepressant', 'isAntianxiety',...
    'anhedonia_minus_anxiety', 'apathy_minus_anxiety',...
    'depression', 'anhedonia', 'anxiety', 'apathy',...
    'subno', 'monthno'});

% writetable(tbl_zscore, 'data_lme.csv');





%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% out-of-month prediction %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% pc_type = 'pc1';
pc_type = 'pc2';

tbl_valid = tbl;
nSub_valid = numel(unique(tbl_valid.subno));



list_month = [1:5];
nMonth = numel(list_month);

result_rmse = NaN(nMonth, 2);
result_logp = NaN(nSub_valid, nMonth, 2);
result_r = NaN(nMonth, 2);
all_y = NaN(nSub_valid, nMonth);
all_yhat_state = NaN(nSub_valid, nMonth);
all_yhat_trait = NaN(nSub_valid, nMonth);

for m = 1:nMonth

    train_idx = (tbl_valid.monthno~=m);
    test_idx = (tbl_valid.monthno==m);

    data_train = tbl_valid(train_idx,:);
    data_test = tbl_valid(test_idx,:);

    % update mean measure based on trained months only
    for s = 1:nSub_valid

        idx_subject_train = (data_train.subno==s);

        subject_mood = data_train.mood_t(idx_subject_train);
        subject_rewSen = data_train.rewSen_t(idx_subject_train);

        mood_mean = nanmean(subject_mood);
        rewSen_mean = nanmean(subject_rewSen);

        % update data_train
        data_train.mood_mean(idx_subject_train) = mood_mean;
        data_train.mood_change(idx_subject_train) = data_train.mood_t(idx_subject_train) - mood_mean;
        data_train.rewSen_mean(idx_subject_train) = rewSen_mean;
        data_train.rewSen_change(idx_subject_train) = data_train.rewSen_t(idx_subject_train) - rewSen_mean;

        % update data_test
        idx_subject_test = (data_test.subno==s);
        data_test.mood_mean(idx_subject_test) = mood_mean;
        data_test.mood_change(idx_subject_test) = data_test.mood_t(idx_subject_test) - mood_mean;
        data_test.rewSen_mean(idx_subject_test) = rewSen_mean;
        data_test.rewSen_change(idx_subject_test) = data_test.rewSen_t(idx_subject_test) - rewSen_mean;
    end

    % fit model
    switch pc_type
        case {'pc1'}

        model_state = fitlme(data_train, 'pc1_t ~ mood_t + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + mood_t + rewSen_change + pc2_t|subno)');
        model_trait = fitlme(data_train, 'pc1_t ~ mood_mean + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + rewSen_change + pc2_t|subno)');
        y = data_test.pc1_t;

        case {'pc2'}

            model_state = fitlme(data_train, 'pc2_t ~ mood_mean + mood_change + rewSen_t + age + gender + education + pc1_t + (1 + mood_change + rewSen_t + pc1_t|subno)');
            model_trait = fitlme(data_train, 'pc2_t ~ mood_mean + mood_change + rewSen_mean + age + gender + education + pc1_t + (1 + mood_change + pc1_t|subno)');
            y = data_test.pc2_t;

    end

    % prediction
    yhat_state = predict(model_state, data_test, 'Conditional', true);
    yhat_trait = predict(model_trait, data_test, 'Conditional', true);

    all_y(:,m) = y;

    % RMSE
    % rmse_state = sqrt(nanmean((yhat_state-y).^2));
    % rmse_trait = sqrt(nanmean((yhat_trait-y).^2));
    % result_rmse(m,1) = rmse_state;
    % result_rmse(m,2) = rmse_trait;

    all_yhat_state(:,m) = yhat_state;
    all_yhat_trait(:,m) = yhat_trait;


    % correlation
    [r_state] = corr(yhat_state, y, 'type','pearson');
    [r_trait] = corr(yhat_trait, y, 'type','pearson');
    result_r(m,1) = r_state;
    result_r(m,2) = r_trait;


    % log predictive density
    s2_state = model_state.MSE;
    s2_trait = model_trait.MSE;

    result_logp(:,m,1) = -0.5*log(2*pi*s2_state) - (y - yhat_state).^2/(2*s2_state);
    result_logp(:,m,2) = -0.5*log(2*pi*s2_trait) - (y - yhat_trait).^2/(2*s2_trait);



end

% compare
logp_state = result_logp(:,:,1);
logp_trait = result_logp(:,:,2);
diff_LPPD = nansum(logp_state) - nansum(logp_trait)
nanmean(logp_state-logp_trait)
nansum(logp_state-logp_trait)
nanmedian(logp_state-logp_trait)

hist(mean(logp_state-logp_trait,2))

for i = 1:5
    signrank(logp_state(:,i),logp_trait(:,i))
    [median(logp_state(:,i)), median(logp_trait(:,i))]
end

% RMSE
rmse_state = sqrt(nanmean((all_yhat_state(:)-all_y(:)).^2));
rmse_trait = sqrt(nanmean((all_yhat_trait(:)-all_y(:)).^2));
result_rmse = [rmse_state, rmse_trait]
100*(rmse_trait-rmse_state)/max(result_rmse)




%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%









%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%% linear mixed-effect model %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
model_full = fitlme(tbl_zscore, 'pc1_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + mood_change + rewSen_change + pc2_t|subno)')

model_full = fitlme(tbl_zscore, 'pc2_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + (1 + mood_change + rewSen_change + pc1_t|subno)')

% model_full = fitlme(tbl_zscore, 'anhedonia_minus_anxiety ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + (1 + mood_change + rewSen_change + pc1_t|subno)')
% model_full = fitlme(tbl_zscore, 'apathy_minus_anxiety ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + (1 + mood_change + rewSen_change + pc1_t|subno)')


% 3 factors/3 pc
model_full = fitlme(tbl_zscore, 'pc1_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc2_t + pc3_t + (1 + mood_change + rewSen_change + pc2_t + pc3_t|subno)')

model_full = fitlme(tbl_zscore, 'pc2_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc3_t + (1 + mood_change + rewSen_change + pc1_t + pc3_t|subno)')

model_full = fitlme(tbl_zscore, 'pc3_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc2_t + (1 + mood_change + rewSen_change + pc1_t + pc2_t|subno)')



% model comparison
model_full = fitlm(tbl_zscore, 'rewSen_mean ~ pc1_mean + pc2_mean + pc3_mean + age + gender + education')
model_reduced = fitlm(tbl_zscore, 'rewSen_mean ~ pc1_mean + pc2_mean + age + gender + education')
% model_reduced = fitlm(tbl_zscore, 'rewSen_mean ~ pc1_mean + pc3_mean + age + gender + education')

LR = 2*(model_full.LogLikelihood - model_reduced.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
df = model_full.NumEstimatedCoefficients - model_reduced.NumEstimatedCoefficients
pval = 1 - chi2cdf(LR, df)


% model_full = fitlme(tbl_zscore, 'pc1_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc2_t + gFactor_t + (1 + mood_change + rewSen_change + pc2_t + gFactor_t|subno)')
% 
% model_full = fitlme(tbl_zscore, 'pc2_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + gFactor_t + (1 + mood_change + rewSen_change + pc1_t + gFactor_t|subno)')
% 
% model_full = fitlme(tbl_zscore, 'gFactor_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc2_t + (1 + mood_change + rewSen_change + pc1_t + pc2_t|subno)')
% 


% model_full = fitlme(tbl_zscore, 'pc1_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc2_t + pc3_t + gFactor_t + (1 + mood_change + rewSen_change + pc2_t + pc3_t + gFactor_t|subno)')
% 
% model_full = fitlme(tbl_zscore, 'pc2_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc3_t + gFactor_t + (1 + mood_change + rewSen_change + pc1_t + pc3_t + gFactor_t|subno)')
% 
% model_full = fitlme(tbl_zscore, 'pc3_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc2_t + gFactor_t + (1 + mood_change + rewSen_change + pc1_t + pc2_t + gFactor_t|subno)')
% 
% model_full = fitlme(tbl_zscore, 'gFactor_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc2_t + pc3_t + (1 + mood_change + rewSen_change + pc1_t + pc2_t + pc3_t|subno)')


%%%%% summary %%%%%
% 2pc
idx_reg = [3:6];

% 3pc
% idx_reg = [4:7];




reg_beta = model_full.Coefficients.Estimate(idx_reg);
reg_se = model_full.Coefficients.SE(idx_reg);
reg_pval = model_full.Coefficients.pValue(idx_reg);



clear comp_pval
zval_diff = (reg_beta(1)-reg_beta(2))./sqrt(reg_se(1)^2+reg_se(2)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_pval(1,:) = [1,2,pval_diff];

zval_diff = (reg_beta(3)-reg_beta(4))./sqrt(reg_se(3)^2+reg_se(4)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_pval(2,:) = [3,4,pval_diff];

clear result_summary
result_summary.beta = reg_beta;
result_summary.se = reg_se;
result_summary.p = reg_pval;
result_summary.pval_diff = comp_pval;




%%%%%% questionaires %%%%%
% % % phq
% model_full = fitlme(tbl_zscore, 'depression ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + anhedonia + anxiety + apathy + (1 + mood_change + rewSen_change + anhedonia + anxiety + apathy|subno)')
% % 
% % % anhedonia
% model_full = fitlme(tbl_zscore, 'anhedonia ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + depression + anxiety + apathy + (1 + mood_change + rewSen_change + depression + anxiety + apathy|subno)')
% % 
% % % gad
% model_full = fitlme(tbl_zscore, 'anxiety ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + depression + anhedonia + apathy + (1 + mood_change + rewSen_change + depression + anhedonia + apathy|subno)')
% % 
% % % apathy
% model_full = fitlme(tbl_zscore, 'apathy ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + depression + anhedonia + anxiety + (1 + mood_change + rewSen_change + depression + anhedonia + anxiety|subno)')
% 
% % reg_beta = model_full.Coefficients.Estimate(2:5);
% % reg_se = model_full.Coefficients.SE(2:5);
% % reg_pval = model_full.Coefficients.pValue(2:5);
% % 
% % clear comp_pval
% % zval_diff = (reg_beta(1)-reg_beta(2))./sqrt(reg_se(1)^2+reg_se(2)^2);
% % if zval_diff>0
% %     pval_diff = 1-cdf('normal',zval_diff,0,1);
% % else
% %     pval_diff = cdf('normal',zval_diff,0,1);
% % end
% % comp_pval(1,:) = [1,2,pval_diff];
% % 
% % zval_diff = (reg_beta(3)-reg_beta(4))./sqrt(reg_se(3)^2+reg_se(4)^2);
% % if zval_diff>0
% %     pval_diff = 1-cdf('normal',zval_diff,0,1);
% % else
% %     pval_diff = cdf('normal',zval_diff,0,1);
% % end
% % comp_pval(2,:) = [3,4,pval_diff];
% % 
% % clear result_summary
% % result_summary.beta = reg_beta;
% % result_summary.se = reg_se;
% % result_summary.p = reg_pval;
% % result_summary.pval_diff = comp_pval;










%%%% pc1 %%%%%
model_full = fitlme(tbl_zscore       , 'pc1_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + mood_change + rewSen_change + pc2_t|subno)')

model_mood_t = fitlme(tbl_zscore     , 'pc1_t ~ mood_t + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + mood_t + rewSen_change + pc2_t|subno)')
model_mood_mean = fitlme(tbl_zscore  , 'pc1_t ~ mood_mean + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + rewSen_change + pc2_t|subno)')
model_mood_change = fitlme(tbl_zscore, 'pc1_t ~ mood_change + rewSen_mean + rewSen_change + age + gender + education + pc2_t + (1 + mood_change + rewSen_change + pc2_t|subno)')


% Bayes factor: state vs trait model
bic_best = model_mood_t.ModelCriterion.BIC;
bic_alternative = model_mood_mean.ModelCriterion.BIC;
bayes_factor = exp((bic_alternative-bic_best)/2);

fprintf('bic_state: %.1f\n', bic_best);
fprintf('bic_trait: %.1f\n', bic_alternative);
fprintf('bayes factor: %.1f\n', bayes_factor)



%%%% pc2 %%%%%
model_full = fitlme(tbl_zscore, 'pc2_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + (1 + mood_change + rewSen_change + pc1_t|subno)')

model_rewSen_t = fitlme(tbl_zscore     , 'pc2_t ~ mood_mean + mood_change + rewSen_t + age + gender + education + pc1_t + (1 + mood_change + rewSen_t + pc1_t|subno)')
model_rewSen_mean = fitlme(tbl_zscore  , 'pc2_t ~ mood_mean + mood_change + rewSen_mean + age + gender + education + pc1_t + (1 + mood_change + pc1_t|subno)')
model_rewSen_change = fitlme(tbl_zscore, 'pc2_t ~ mood_mean + mood_change + rewSen_change + age + gender + education + pc1_t + (1 + mood_change + rewSen_change + pc1_t|subno)')


bic_best = model_rewSen_mean.ModelCriterion.BIC;
bic_alternative = model_rewSen_t.ModelCriterion.BIC;
bayes_factor = exp((bic_alternative-bic_best)/2);

fprintf('bic_trait: %.1f\n', bic_alternative);
fprintf('bic_state: %.1f\n', bic_best);
fprintf('bayes factor: %.1f\n', bayes_factor)




%%%% pc3 %%%%%
% model_full = fitlme(tbl_zscore, 'pc3_t ~ mood_mean + mood_change + rewSen_mean + rewSen_change + age + gender + education + pc1_t + pc2_t + (1 + mood_change + rewSen_change + pc1_t + pc2_t|subno)')
% 
% model_rewSen_t = fitlme(tbl_zscore     , 'pc3_t ~ mood_mean + mood_change + rewSen_t + age + gender + education + pc1_t + pc2_t + (1 + mood_change + rewSen_t + pc1_t + pc2_t|subno)')
% model_rewSen_mean = fitlme(tbl_zscore  , 'pc3_t ~ mood_mean + mood_change + rewSen_mean + age + gender + education + pc1_t + pc2_t + (1 + mood_change + pc1_t + pc2_t|subno)')
% model_rewSen_change = fitlme(tbl_zscore, 'pc3_t ~ mood_mean + mood_change + rewSen_change + age + gender + education + pc1_t + pc2_t + (1 + mood_change + rewSen_change + pc1_t + pc2_t|subno)')
% 
% 
% bic_best = model_rewSen_mean.ModelCriterion.BIC;
% bic_alternative = model_rewSen_t.ModelCriterion.BIC;
% bayes_factor = exp((bic_alternative-bic_best)/2)





%%%% figure: bar %%%%%
% yrange = [-0.4,0.2];
% list_ytick = [-0.4:0.2:0.2];

% yrange = [-0.4,0.4];
% list_ytick = [-0.4:0.2:0.4];

yrange = [-0.45,0.2];
list_ytick = [-0.4:0.2:0.2];

% yrange = [-0.6,0.6];
% list_ytick = [-0.6:0.3:0.6];

clear h_data
yscale = max(yrange)-min(yrange);

list_color = {
    [0.5020, 0, 0.4549];
    [0.5020, 0, 0.4549];
    [0.1608, 0.5490, 0.5490];
    [0.1608, 0.5490, 0.5490];
    };

figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*1.1;
fg.pp(4) = fg.pp(4)*1.2;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on

xline(2.5,...
    'linestyle', '--',...
    'linewidth', 2,...
    'color', [0.5,0.5,0.5]);
for i = 1:4

    xData = i;
    yData = result_summary.beta(i);
    yData_sem = result_summary.se(i);
    yData_pval = result_summary.p(i);

    h = bar(xData, yData,...
        'linewidth', 2,...
        'barwidth', 0.35,...
        'facecolor', list_color{i},...
        'edgecolor', 'k');

    errorbar(xData, yData, yData_sem,...
        'linestyle', 'none',...
        'linewidth', 2,...
        'color', 'k',...
        'CapSize',16);


    pval = yData_pval;
    if pval<0.05
        if pval<0.001
            text_pval = 'P<0.001';
        elseif pval<0.01
            text_pval = sprintf('P=%.3f',pval);
        else
            text_pval = sprintf('P=%.2f',pval);
        end
        xpos = xData;

        if yData<0
            ypos = yData - yData_sem - yscale*0.05;
        else
            ypos = yData + yData_sem + yscale*0.05;
        end
        text(xpos, ypos, text_pval,...
            'fontsize',20,...
            'horizontalalignment', 'center',...
            'verticalalignment', 'middle',...
            'color', 'k');
    end


end

idx_sig = 0;
for i = 1:size(result_summary.pval_diff,1)

    pval_diff = result_summary.pval_diff(i,3);
    if pval_diff<0.05
        idx_sig = idx_sig + 1;
        if pval_diff<0.001
            text_pval = 'P<0.001';
        elseif pval_diff<0.01
            text_pval = sprintf('P=%.3f',pval_diff);
        else
            text_pval = sprintf('P=%.2f',pval_diff);
        end
        xpos = result_summary.pval_diff(i,[1,2]);
        ypos = max(max(result_summary.beta(xpos)+result_summary.se(xpos)),0)*[1,1] + yscale*0.1;
        plot(xpos,ypos,...
            'linestyle', '-',...
            'linewidth', 4,...
            'color', 'k');
        text(mean(xpos), mean(ypos), text_pval,...
            'fontsize',20,...
            'horizontalalignment', 'center',...
            'verticalalignment', 'bottom',...
            'color', 'k');

    end
end

hold off
set(gca,'fontsize',28,'linewidth',2);
xlabel(sprintf('\n'));
ylabel('Regression coefficient');

xlim([0.5,4.5]);
ylim(yrange);
set(gca,'YTick',list_ytick);

set(gca,'XTick',[1,2,3,4],'XTickLabel',{});
text_xticklabel = {'Mean', 'Change', 'Mean', 'Change'};

for i = 1:4
    xpos = i;
    ypos = min(yrange) - (max(yrange)-min(yrange))*0.02;
    text(xpos, ypos, text_xticklabel{i},...
        'fontsize', 28,...
        'color', list_color{i},...
        'HorizontalAlignment', 'Center',...
        'VerticalAlignment', 'top');

end

xpos = 1.5;
ypos = min(yrange) - (max(yrange)-min(yrange))*0.12;
text(xpos, ypos, 'Baseline mood',...
    'fontsize', 28,...
    'color', list_color{1},...
    'HorizontalAlignment', 'Center',...
    'VerticalAlignment', 'top');

xpos = 3.5;
ypos = min(yrange) - (max(yrange)-min(yrange))*0.12;
text(xpos, ypos, 'Reward sensitivity',...
    'fontsize', 28,...
    'color', list_color{3},...
    'HorizontalAlignment', 'Center',...
    'VerticalAlignment', 'top');



% output figure
% fig_file = fullfile(dirFig, 'monthly_reg_pc1_fullmodel');
fig_file = fullfile(dirFig, 'monthly_reg_pc2_fullmodel');
% fig_file = fullfile(dirFig, 'monthly_reg_pc3_fullmodel');

% fig_file = fullfile(dirFig, 'monthly_reg_phq_fullmodel');
% fig_file = fullfile(dirFig, 'monthly_reg_anhedonia_fullmodel');
% fig_file = fullfile(dirFig, 'monthly_reg_gad_fullmodel');
% fig_file = fullfile(dirFig, 'monthly_reg_apathy_fullmodel');
print(fig_file, '-dpdf');









%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% correlation %%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% mood_mean X pc1_mean (quantile) %%%%%
nBin = 20;

x = tbl.mood_mean;

y = tbl.pc1_mean;
% y = tbl.pc2_mean;
% y = tbl.pc3_mean;

% y = tbl.pc2_mean;
% y = tbl.pc1_t_residual;

x = nanmean(reshape(x,[],nMonth),2);
y = nanmean(reshape(y,[],nMonth),2);
[rho,pval] = corr(x,y,'type','spearman','row','pairwise');


bin_x_mean = NaN(nBin,1);
bin_x_sem = NaN(nBin,1);
bin_y_mean = NaN(nBin,1);
bin_y_sem = NaN(nBin,1);
list_bin = prctile(x, linspace(0,100,nBin+1));
for i = 1:nBin

    if i~=nBin
        idx_select = (x>=list_bin(i)) & (x<list_bin(i+1));
    else
        idx_select = (x>=list_bin(i)) & (x<=list_bin(i+1));
    end

    x_select = x(idx_select);
    y_select = y(idx_select);

    bin_x_mean(i) = nanmean(x_select);
    bin_x_sem(i) = nanstd(x_select)./sqrt(numel(x_select));

    bin_y_mean(i) = nanmean(y_select);
    bin_y_sem(i) = nanstd(y_select)./sqrt(numel(y_select));

end

figure;
fg = fig_setting_default();
% fg.pp(3) = fg.pp(3)*0.9;
fg.pp(3) = fg.pp(3)*1;
fg.pp(4) = fg.pp(4)*1.4;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on

reg_beta = glmfit(bin_x_mean,bin_y_mean);
xval = [min(bin_x_mean);max(bin_x_mean)];
yval = glmval(reg_beta,xval,'identity');
plot(xval,yval,...
    'linestyle','-',...
    'linewidth', 10,...
    'color', 'k');

plot(bin_x_mean, bin_y_mean,...
    'linestyle','none',...
    'marker', 'o',...
    'markersize', 20,...
    'markerfacecolor', [0.5020, 0, 0.4549],...
    'markeredgecolor', 'w',...
    'linewidth', 2);
e = errorbar(bin_x_mean, bin_y_mean, bin_x_sem);
set(e,...
    'linestyle', 'none',...
    'color', 'k',...
    'linewidth', 2,...
    'CapSize',0);

hold off

set(gca,'fontsize',35,'linewidth',2);
xlabel('Baseline mood');
ylabel(sprintf('General depression\ndimension'));

% ylabel('Factor 1');
% ylabel('Factor 2');
% ylabel('Factor 3');

% title('Trait')
xlim([0,100]);
ylim([-3.5,3.5]);

set(gca, 'xtick',[0:25:100])
set(gca, 'ytick', [-3:1.5:3]);

xrange = xlim;
yrange = ylim;
if pval<0.001
    text_rho = sprintf('%.2f', rho);
    % text_rho(2) = [];
    % text_rho_pval = sprintf('$\\rho=%s$\n$P<.001$', text_rho);
    text_rho_pval = sprintf('$\\rho=%s$\n$P<0.001$', text_rho);
else
    text_rho = sprintf('%.2f', rho);
    % text_rho(2) = [];
    text_pval = sprintf('%.3f', pval);
    % text_pval(1) = [];
    text_rho_pval = sprintf('$\\rho=%s$\n$P=%s$', text_rho, text_pval);
end
text(min(xrange)+range(xrange)*0.03, min(yrange)+range(yrange)*0.03, text_rho_pval,...
    'fontsize', 30,...
    'HorizontalAlignment', 'left',...
    'VerticalAlignment', 'bottom',...
    'interpreter', 'latex');


fig_file = fullfile(dirFig, 'monthly_corr_moodMean_pc1Mean_quantile');
print(fig_file, '-dpdf');




%%%%% rewSen_mean X pc2_mean (quantile) %%%%%
nBin = 20;

x = tbl.rewSen_mean;

y = tbl.pc2_mean;
% y = tbl.pc2_t_residual;

% y = tbl.anhedonia_minus_anxiety;
% y = tbl.apathy_minus_anxiety;
% y = tbl.anhedonia;
% y = tbl.apathy;
% y = tbl.anxiety;
% y = tbl.depression;

% y = tbl.pc1_mean;
% y = tbl.pc2_mean;
% y = tbl.pc3_mean;
% y = tbl.pc2_mean + tbl.pc3_mean;



x = nanmean(reshape(x,[],nMonth),2);
y = nanmean(reshape(y,[],nMonth),2);
[rho,pval] = corr(x,y,'type','spearman')


bin_x_mean = NaN(nBin,1);
bin_x_sem = NaN(nBin,1);
bin_y_mean = NaN(nBin,1);
bin_y_sem = NaN(nBin,1);
list_bin = prctile(x, linspace(0,100,nBin+1));
for i = 1:nBin

    if i~=nBin
        idx_select = (x>=list_bin(i)) & (x<list_bin(i+1));
    else
        idx_select = (x>=list_bin(i)) & (x<=list_bin(i+1));
    end

    x_select = x(idx_select);
    y_select = y(idx_select);

    bin_x_mean(i) = nanmean(x_select);
    bin_x_sem(i) = nanstd(x_select)./sqrt(numel(x_select));

    bin_y_mean(i) = nanmean(y_select);
    bin_y_sem(i) = nanstd(y_select)./sqrt(numel(y_select));

end

figure;
fg = fig_setting_default();
% fg.pp(3) = fg.pp(3)*0.9;
fg.pp(3) = fg.pp(3)*1;
fg.pp(4) = fg.pp(4)*1.4;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on

reg_beta = glmfit(bin_x_mean,bin_y_mean);
xval = [min(bin_x_mean);max(bin_x_mean)];
yval = glmval(reg_beta,xval,'identity');
plot(xval,yval,...
    'linestyle','-',...
    'linewidth', 10,...
    'color', 'k');

plot(bin_x_mean, bin_y_mean,...
    'linestyle','none',...
    'marker', 'o',...
    'markersize', 20,...
    'markerfacecolor', [0.1608, 0.5490, 0.5490],...
    'markeredgecolor', 'w',...
    'linewidth', 2);
e = errorbar(bin_x_mean, bin_y_mean, bin_x_sem);
set(e,...
    'linestyle', 'none',...
    'color', 'k',...
    'linewidth', 2,...
    'CapSize',0);

hold off
set(gca,'fontsize',35,'linewidth',2);
xlabel('Reward sensitivity');
ylabel(sprintf('Motivation-anxiety\ncontrast dimension'));

% ylabel('PC3');

% ylabel('Factor 1');
% ylabel('Factor 2');
% ylabel('Factor 3');

% title('Trait')
xlim([-60,0]);
ylim([-1.5,1.5]);

set(gca,...
    'xtick',[-60:20:0],...
    'ytick', [-1.2:0.6:1.2]);

xrange = xlim;
yrange = ylim;
if pval<0.001
    text_rho = sprintf('%.2f', rho);
    % text_rho(2) = [];
    % text_rho_pval = sprintf('$\\rho=%s$\n$P<.001$', text_rho);
    text_rho_pval = sprintf('$\\rho=%s$\n$P<0.001$', text_rho);
else
    text_rho = sprintf('%.2f', rho);
    % text_rho(2) = [];
    text_pval = sprintf('%.3f', pval);
    % text_pval(1) = [];
    text_rho_pval = sprintf('$\\rho=%s$\n$P=%s$', text_rho, text_pval);
end
text(min(xrange)+range(xrange)*0.03, min(yrange)+range(yrange)*0.03, text_rho_pval,...
    'fontsize', 30,...
    'HorizontalAlignment', 'left',...
    'VerticalAlignment', 'bottom',...
    'interpreter', 'latex');

fig_file = fullfile(dirFig, 'monthly_corr_rewSenMean_pc2Mean_quantile');
print(fig_file, '-dpdf');



%%%%% mood_change X pc1_change (bar) %%%%%
x = tbl.mood_change;

y = tbl.pc1_t - tbl.pc1_mean;

% y = tbl.pc1_t_residual;
% y = tbl.pc2_t_residual;
% y = tbl.pc3_t_residual;

% y = tbl.pc1_t;
% y = tbl.pc2_t;
% y = tbl.pc3_t;


x = reshape(x,[],nMonth);
y = reshape(y,[],nMonth);
% y = y - repmat(nanmean(y,2), 1, nMonth);

nSub = size(x,1);
category_y = NaN(nSub, 2);
for s = 1:nSub

    current_x = x(s,:);
    current_y = y(s,:);

    % decrease
    idx_select = (current_x<0);
    category_y(s,1) = nanmean(current_y(idx_select));

    % increase
    idx_select = (current_x>=0);
    category_y(s,2) = nanmean(current_y(idx_select));

end


% figure
figure;
fg = fig_setting_default();
% fg.pp(3) = fg.pp(3)*0.9;
fg.pp(3) = fg.pp(3)*1;
fg.pp(4) = fg.pp(4)*1.4;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on
% yline(0,...
%     'linestyle', '--',...
%     'linewidth', 2,...
%     'color', [0.5,0.5,0.5]);

xData = [1,2];
yData = nanmean(category_y,1);
yData_sem = nanstd(category_y, 0, 1)./sqrt(nSub);
h = bar(xData, yData,...
    'linewidth', 2,...
    'barwidth', 0.35,...
    'facecolor', [0.5020, 0, 0.4549],...
    'edgecolor', 'k');
errorbar(xData, yData, yData_sem,...
    'linestyle', 'none',...
    'linewidth', 2,...
    'color', 'k',...
    'CapSize',16);

% difference
pval_diff = signrank(category_y(:,1),category_y(:,2));
if pval_diff<0.05
    if pval_diff<0.001
        % text_pval = 'P<.001';
        text_pval = 'P<0.001';
    elseif pval_diff<0.01
        text_pval = sprintf('P=%.3f',pval_diff);
        % text_pval(3) = [];
    else
        text_pval = sprintf('P=%.2f',pval_diff);
        % text_pval(3) = [];
    end
    xpos = [1,2];
    ypos = max(max(yData+yData_sem),0)*[1,1] + 0.02;
    plot(xpos,ypos,...
        'linestyle', '-',...
        'linewidth', 4,...
        'color', 'k');
    text(mean(xpos), mean(ypos), text_pval,...
        'fontsize',30,...
        'horizontalalignment', 'center',...
        'verticalalignment', 'bottom',...
        'color', 'k');

end

hold off

set(gca,'fontsize',35,'linewidth',2);
xlabel('Baseline mood');
ylabel(sprintf('General depression\ndimension'));

% ylabel('Factor 1');
% ylabel('Factor 2');
% ylabel('Factor 3');

% title('State')

xlim([0.5,2.5]);
ylim([-0.12,0.12]);
set(gca,'YTick',[-0.1:0.1:0.2]);
set(gca,'XTick',[1,2],'XTickLabel',{'Decrease', 'Increase'});

% output figure
fig_file = fullfile(dirFig, 'monthly_moodChange_pc1Change_bar');
print(fig_file, '-dpdf');



%%%%% rewSen_change X pc2_change (bar) %%%%%
x = tbl.rewSen_change;

y = tbl.pc2_t - tbl.pc2_mean;

% y = tbl.anhedonia_minus_anxiety;


% y = tbl.pc2_t;

% y = tbl.pc1_t_residual;
% y = tbl.pc2_t_residual;
% y = tbl.pc3_t_residual;



x = reshape(x,[],nMonth);
y = reshape(y,[],nMonth);
% y = y - repmat(nanmean(y,2), 1, nMonth);

nSub = size(x,1);
category_y = NaN(nSub, 2);
for s = 1:nSub

    current_x = x(s,:);
    current_y = y(s,:);

    % decrease
    idx_select = (current_x<0);
    category_y(s,1) = nanmean(current_y(idx_select));

    % increase
    idx_select = (current_x>=0);
    category_y(s,2) = nanmean(current_y(idx_select));

end


% figure
figure;
fg = fig_setting_default();
% fg.pp(3) = fg.pp(3)*0.9;
fg.pp(3) = fg.pp(3)*1;
fg.pp(4) = fg.pp(4)*1.4;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on
% yline(0,...
%     'linestyle', '--',...
%     'linewidth', 2,...
%     'color', [0.5,0.5,0.5]);

xData = [1,2];
yData = nanmean(category_y,1);
yData_sem = nanstd(category_y, 0, 1)./sqrt(nSub);
h = bar(xData, yData,...
    'linewidth', 2,...
    'barwidth', 0.35,...
    'facecolor', [0.1608, 0.5490, 0.5490],...
    'edgecolor', 'k');
errorbar(xData, yData, yData_sem,...
    'linestyle', 'none',...
    'linewidth', 2,...
    'color', 'k',...
    'CapSize',16);

% difference
pval_diff = signrank(category_y(:,1),category_y(:,2))
if pval_diff<0.05
    if pval_diff<0.001
        text_pval = 'P<.001';
    else
        text_pval = sprintf('P=%.3f',pval_diff);
        text_pval(3) = [];
    end
    xpos = [1,2];
    ypos = max(max(yData+yData_sem),0)*[1,1] + 0.1;
    plot(xpos,ypos,...
        'linestyle', '-',...
        'linewidth', 4,...
        'color', 'k');
    text(mean(xpos), mean(ypos), text_pval,...
        'fontsize',30,...
        'horizontalalignment', 'center',...
        'verticalalignment', 'bottom',...
        'color', 'k');

end

hold off

set(gca,'fontsize',35,'linewidth',2);
xlabel('Reward sensitivity');
ylabel(sprintf('Motivation-anxiety\ncontrastdimension'));
% ylabel('PC3');

% ylabel('Factor 1');
% ylabel('Factor 2');
% ylabel('Factor 3');

% title('State')

xlim([0.5,2.5]);
ylim([-0.12,0.12]);
set(gca,'YTick',[-0.1:0.1:0.2]);
set(gca,'XTick',[1,2],'XTickLabel',{'Decrease', 'Increase'});

fig_file = fullfile(dirFig, 'monthly_rewSenChange_pc2Change_bar');
print(fig_file, '-dpdf');


















%% fig 5: low vs high PC2 on learning performance
% data_type = 'dense';
data_type = 'dense_all';
% data_type = 'monthly';



list_trial = [1:30];

list_color = {
    [0, 0.4453, 0.6953];
    [0.4,0.4,0.4]; % dark gray
    };
text_legend = {
    'High: model';
    'High: data';
    'Low: model';
    'Low: data';
    };


%%%%%%%%%%%%%%%%%
%%%%% dense %%%%%
%%%%%%%%%%%%%%%%%
yData = [];
yData_model = [];

dummy_group = [];

list_method = {'pca'};
nMethod = numel(list_method);

list_rotation = {'none'};
nRotation = numel(list_rotation);

factor_score.pca.none = [];

switch data_type
    case {'dense'}

        for v = 1:2

            list_block = list_version{v,2};
            nBlock = numel(list_block);
            nSurvey_max = list_version{v,5};

            %%%%% factor scores %%%%%
            for idx_method = 1:nMethod

                % method_name
                method_name = list_method{idx_method};

                for idx_rotation = 1:nRotation

                    % rotation_type
                    rotation_type = list_rotation{idx_rotation};

                    data_score = matchData{v}.factor_score.(method_name).(rotation_type);
                    data_score = nanmean(data_score,3); % average across time

                    % mergeData
                    factor_score.(method_name).(rotation_type) = [...
                        factor_score.(method_name).(rotation_type);
                        data_score];

                end
            end

            % data
            behavior_data = nanmean(matchData{v}.behavior.choice_pGood_smooth(:,list_trial,:),3);
            % behavior_data = nanmean(matchData{v}.behavior.choice_isGood(:,list_trial,:),3);
            yData = [yData; behavior_data];

            % model
            model_data = nanmean(matchData{v}.model_learning{1}.choice_pGood(:,list_trial,:), 3);
            yData_model = [yData_model; model_data];

            % dummy
            nSub = size(behavior_data,1);
            dummy_group = [dummy_group; ones(nSub,1)*(v-2)*-1];

        end

    case {'monthly'}

         text_title = 'Monthly';

        v = 3;

        list_block = list_version{v,2};
        nBlock = numel(list_block);
        nSurvey_max = list_version{v,5};

        %%%%% factor scores %%%%%
        for idx_method = 1:nMethod

            % method_name
            method_name = list_method{idx_method};

            for idx_rotation = 1:nRotation

                % rotation_type
                rotation_type = list_rotation{idx_rotation};

                data_score = nonmatchData{v}.factor_score.(method_name).(rotation_type);
                data_score = nanmean(data_score,3); % average across time

                % mergeData
                factor_score.(method_name).(rotation_type) = [...
                    factor_score.(method_name).(rotation_type);
                    data_score];

            end
        end

        % data
        behavior_data = nanmean(nonmatchData{v}.behavior.choice_pGood_smooth(:,list_trial,:),3);
        % behavior_data = nanmean(nonmatchData{v}.behavior.choice_isGood(:,list_trial,:),3);
        yData = [yData; behavior_data];

        % model
        model_data = nanmean(nonmatchData{v}.model_learning{1}.choice_pGood(:,list_trial,:), 3);
        yData_model = [yData_model; model_data];

        % dummy
        nSub = size(behavior_data,1);
        dummy_group = [dummy_group; ones(nSub,1)*(v-2)*-1];


    case {'dense_all'}

        text_title = 'Dense sampling';

        for v = 1:2

            list_block = list_version{v,2};
            nBlock = numel(list_block);
            nSurvey_max = list_version{v,5};

            %%%%% factor scores %%%%%
            for idx_method = 1:nMethod

                % method_name
                method_name = list_method{idx_method};

                for idx_rotation = 1:nRotation

                    % rotation_type
                    rotation_type = list_rotation{idx_rotation};

                    data_score = nonmatchData{v}.factor_score.(method_name).(rotation_type);
                    data_score = nanmean(data_score,3); % average across time

                    % mergeData
                    factor_score.(method_name).(rotation_type) = [...
                        factor_score.(method_name).(rotation_type);
                        data_score];

                end
            end

            % data
            behavior_data = nanmean(nonmatchData{v}.behavior.choice_pGood_smooth(:,list_trial,:),3);
            % behavior_data = nanmean(nonmatchData{v}.behavior.choice_isGood(:,list_trial,:),3);
            yData = [yData; behavior_data];

            % model
            model_data = nanmean(nonmatchData{v}.model_learning{1}.choice_pGood(:,list_trial,:), 3);
            yData_model = [yData_model; model_data];

            % dummy
            nSub = size(behavior_data,1);
            dummy_group = [dummy_group; ones(nSub,1)*(v-2)*-1];

        end

end


pca_data = factor_score.pca.none;
pc1 = pca_data(:,1);
pc2 = pca_data(:,2);

q_val = pc2;

% regress out pc1 from pc2
% regressor_out = [pc1];
% [reg_beta, dev, stats] = glmfit(regressor_out, pc2);
% yval = glmval(reg_beta, regressor_out, 'identity');
% pc2_residual = pc2 - yval;
% q_val = pc2_residual;




clear h_data nSub_group
figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*0.8;
fg.pp(4) = fg.pp(4)*1;


set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on

subject_data = yData;
subject_data = subject_data*100;

subject_data_model = yData_model;
subject_data_model = subject_data_model*100;

list_cutoff = prctile(q_val, [0:20:100]); % 20%
% list_cutoff = prctile(q_val, [0:25:100]); % 25%
% list_cutoff = prctile(q_val, [0:(100/3):100]); % 33%

data_category = cell(2,1);
idx = 0;
for g = 1:2

    switch g
        case {1}
            idx_select = (q_val>list_cutoff(end-1));
        case {2}
            idx_select = (q_val<list_cutoff(2));
    end
    current_data = subject_data(idx_select,:);
    data_category{g} = current_data;

    nSub = size(current_data,1);
    nSub_group(g) = nSub;

    meanData = nanmean(current_data,1);
    semData = nanstd(current_data,0,1)./sqrt(nSub);


    current_data_model = subject_data_model(idx_select,:);
    meanData_model = nanmean(current_data_model,1);


    %%%%% model %%%%%
    [hl] = plot(list_trial, meanData_model,...
        'Color', list_color{g},...
        'LineStyle', '--',...
        'LineWidth', 2);

    idx = idx + 1;
    h_data(idx) = hl;


    %%%%% data %%%%%
    [hl, hp] = boundedline(...
        list_trial, meanData, semData,...
        'alpha');

    set(hl,...
        'Linesmoothing', 'on',...
        'Color', list_color{g},...
        'LineStyle', '-',...
        'LineWidth', 4);

    % set(hl,...
    %     'Linesmoothing', 'on',...
    %     'Color', list_color{g},...
    %     'LineStyle', '-',...
    %     'LineWidth', 4,...
    %     'marker','o',...
    %     'markersize', 6);

    set(hp,...
        'Linesmoothing', 'on',...
        'FaceColor', list_color{g});

    idx = idx + 1;
    h_data(idx) = hl;


end
set(gca,'fontsize', 28, 'linewidth', 2);
ylabel('Learning performance (%)');
xlim([0,31]);

yrange = [40,100];
ylim(yrange);
xlabel('Trial number');
set(gca,'XTick',[0:10:30],...
    'YTick',[yrange(1):20:yrange(2)]);

%%%%% additional stats %%%%%
x1 = data_category{1};
x2 = data_category{2};

hold on
nBin = 3;
% nBin = 5;
pval_all = NaN(1,nBin);
for i = 1:nBin
    idx_trial = [1:30/nBin] + (i-1)*(30/nBin);
    pval = ranksum(nanmean(x1(:,idx_trial),2), nanmean(x2(:,idx_trial),2));
    pval_all(i) = pval;

    if pval<0.05
        
        xpos = idx_trial;
        ypos = idx_trial*0+95;
        plot(xpos, ypos,...
            'linestyle', '-',...
            'color', 'k',...
            'linewidth', 4);

        if pval<0.05 & pval>0.01
            text_pval = sprintf('p=%.2f', pval);
        elseif pval<0.01 & pval>0.001
            text_pval = sprintf('p=%.3f', pval);
        elseif pval<0.001
            text_pval = 'p<0.001';
        end
        text(mean(xpos), mean(ypos), text_pval,...
            'fontsize', 20,...
            'HorizontalAlignment', 'center',...
            'VerticalAlignment', 'bottom')

    end

end
hold off

%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% title(text_title);

switch data_type
    case {'dense_all'}
        h_legend = legend(h_data, text_legend,...
            'fontsize', 24,...
            'location', 'SouthEast');
end


% output figure
fig_file = fullfile(dirFig, sprintf('behavior_trajectory_learning_%s', data_type));
print(fig_file, '-dpdf');












%% supplementary fig: histogram of number of plays
switch dataset_name
    case {'nonmatch'}

        list_title_name = {
            sprintf('Depressed\nDense sampling');
            sprintf('Non-depressed\n');
            sprintf('Depressed\nMonthly follow-up');
            };

        for v = 1:nVersion

            subject_nPlay = sum(~isnan(allData{v}.behavior.choice_pGood_average),2);
            max_play = max(list_version{v,2});

            mean(subject_nPlay/max_play)

            summary_nPlay = tabulate(subject_nPlay);
            xData = summary_nPlay(:,1);
            yData = summary_nPlay(:,2);

            figure;
            fg = fig_setting_default();
            fg.pp(3) = fg.pp(3)*0.9;
            set(gcf,...
                'Position',fg.pp,...
                'PaperPosition', fg.pp,...
                'PaperSize', fg.pp([3:4]));
            set(gcf, 'PaperPositionMode', 'Auto');
            hold on

            bar(xData, yData, 0.9*(max_play/7),...
                'linewidth', 2,...
                'facecolor', [0.3,0.3,0.3],...
                'edgecolor', 'w')

            hold off
            set(gca, 'fontsize', 28, 'linewidth', 2);
            set(gca, 'XTick', [1:max_play]);
            xlim([0.5, max_play+0.5]);
            xlabel('Number of completed plays');
            ylabel('Number of participants');

            switch v
                case {1}
                    ylim([0,300]);
                    set(gca, 'YTick', [0:100:300]);
                case {2}
                    ylim([0,120]);
                    set(gca, 'YTick', [0:40:120]);
                case {3}
                    ylim([0,150]);
                    set(gca, 'YTick', [0:50:150]);
            end

            title(list_title_name{v});

            % output figure
            fig_file = fullfile(dirFig, sprintf('%s_%s_completedPlays', dataset_name, list_version{v,1}));
            print(fig_file, '-dpdf');

        end


    case {'match'}

        list_title_name = {
            sprintf('MDE\nDense sampling');
            sprintf('Control\n');
            };

        for v = 1:2

            subject_nPlay = sum(~isnan(allData{v}.behavior.choice_pGood_average),2);
            max_play = max(list_version{v,2});

            mean(subject_nPlay/max_play)

            summary_nPlay = tabulate(subject_nPlay);
            xData = summary_nPlay(:,1);
            yData = summary_nPlay(:,2);

            figure;
            fg = fig_setting_default();
            fg.pp(3) = fg.pp(3)*0.9;
            set(gcf,...
                'Position',fg.pp,...
                'PaperPosition', fg.pp,...
                'PaperSize', fg.pp([3:4]));
            set(gcf, 'PaperPositionMode', 'Auto');
            hold on

            bar(xData, yData, 0.9*(max_play/7),...
                'linewidth', 2,...
                'facecolor', [0.3,0.3,0.3],...
                'edgecolor', 'w')

            hold off
            set(gca, 'fontsize', 28, 'linewidth', 2);
            set(gca, 'XTick', [1:max_play]);
            xlim([0.5, max_play+0.5]);
            xlabel('Number of completed plays');
            ylabel('Number of participants');

            ylim([0,100]);
            set(gca, 'YTick', [0:50:100]);


            title(list_title_name{v});

            % output figure
            fig_file = fullfile(dirFig, sprintf('%s_%s_completedPlays', dataset_name, list_version{v,1}));
            print(fig_file, '-dpdf');

        end

end



%% SM: performance over plays

data_type = 'pChoice';
% data_type = 'happiness';

switch data_type
    case {'pChoice'}

        data_select = {
            nonmatchData{1}.behavior.choice_pGood_average*100;
            nonmatchData{2}.behavior.choice_pGood_average*100;
            nonmatchData{3}.behavior.choice_pGood_average*100;
            matchData{1}.behavior.choice_pGood_average*100;
            matchData{2}.behavior.choice_pGood_average*100};

    case {'happiness'}

        data_select = {
            nonmatchData{1}.behavior.happiness_mean;
            nonmatchData{2}.behavior.happiness_mean;
            nonmatchData{3}.behavior.happiness_mean;
            matchData{1}.behavior.happiness_mean;
            matchData{2}.behavior.happiness_mean};

end


list_title_name = {
    sprintf('Depressed\nDense sampling');
    sprintf('Non-depressed\nDense sampling');
    sprintf('Depressed\nMonthly follow-up');
    sprintf('MDD\nDense sampling');
    sprintf('Control\n');
    };

list_dataset = {
    'depression_dense';
    'community_dense';
    'depression_monthly';
    'MDD';
    'control';
    };


%%%%% load practice %%%%%
switch data_type
    case {'pChoice'}

        data_practice = {
            nanmean(nonmatchData{4}.behavior.choice_pGood_average,2)*100;
            nanmean(nonmatchData{5}.behavior.choice_pGood_average,2)*100;
            nanmean(nonmatchData{6}.behavior.choice_pGood_average,2)*100;
            };

    case {'happiness'}

        data_practice = {
            nanmean(nonmatchData{4}.behavior.happiness_mean,2);
            nanmean(nonmatchData{5}.behavior.happiness_mean,2);
            nanmean(nonmatchData{6}.behavior.happiness_mean,2);
            };

end

% matched depression
sublist_match = matchData{1}.sublist;
sublist_nonmatch = nonmatchData{4}.sublist;
switch data_type
    case {'pChoice'}
        behavior_nonmatch = nanmean(nonmatchData{4}.behavior.choice_pGood_average,2)*100;
    case {'happiness'}
        behavior_nonmatch = nanmean(nonmatchData{4}.behavior.happiness_mean,2);
end
nSub_match = numel(sublist_match);
temp_data = NaN(nSub_match, 1);
for s = 1:nSub_match
    idx_select = strcmp(sublist_nonmatch, sublist_match{s});
    temp_data(s,1) = behavior_nonmatch(idx_select);
end
data_practice{4,1} = temp_data;

% matched community
sublist_match = matchData{2}.sublist;
sublist_nonmatch = nonmatchData{5}.sublist;
switch data_type
    case {'pChoice'}
        behavior_nonmatch = nanmean(nonmatchData{5}.behavior.choice_pGood_average,2)*100;
    case {'happiness'}
        behavior_nonmatch = nanmean(nonmatchData{5}.behavior.happiness_mean,2);
end
nSub_match = numel(sublist_match);
temp_data = NaN(nSub_match, 1);
for s = 1:nSub_match
    idx_select = strcmp(sublist_nonmatch, sublist_match{s});
    temp_data(s,1) = behavior_nonmatch(idx_select);
end
data_practice{5,1} = temp_data;

%%%%%%%%%%%%%%%%%%%%%%%%%


%%%%% stats %%%%%
v = 3;
x1 = data_practice{v};
x2 = nanmean(data_select{v},2);
[nanmean(x1), nanmean(x2)]
signrank(x1,x2)

% regression
v = 3;
yData = data_select{v};

nSub = size(yData,1);
nBlock = size(yData,2);
blockno = repmat([1:nBlock], nSub, 1);
subno = repmat([1:nSub]', 1, nBlock);

T_data = array2table([yData(:), blockno(:), subno(:)],...
    'VariableNames', {'y', 'block', 'subject'});

fitlme(T_data, 'y ~ block + (1+block|subject)')


for v = 1:5

    clear h_data;

    figure;
    fg = fig_setting_default();
    % fg.pp(3) = fg.pp(3)*0.9;
    set(gcf,...
        'Position',fg.pp,...
        'PaperPosition', fg.pp,...
        'PaperSize', fg.pp([3:4]));
    set(gcf, 'PaperPositionMode', 'Auto');
    hold on

    plot([1.5;1.5], [0;100],...
        'linestyle', '--',...
        'linewidth', 2,...
        'color', 'black');



    %%%%% practice %%%%%
    behavior_data = data_practice{v};

    nSub = size(behavior_data,1);

    meanData = nanmean(behavior_data,1);
    semData = nanstd(behavior_data,0,1)./sqrt(nSub);


    h = plot(1, meanData,...
        'linestyle', 'none',...
        'linewidth', 2,...
        'marker', 'o',...
        'markersize', 16,...
        'markeredgecolor','k',...
        'markerfacecolor', 'w');
    h_data(1) = h;

    errorbar(1, meanData, semData,....
        'linestyle', 'none',...
        'linewidth', 2,...
        'color', 'k');



    %%%%% included plays %%%%%
    behavior_data = data_select{v};

    nSub = size(behavior_data,1);
    nBlock = size(behavior_data,2);
    list_block = [1:nBlock];

    meanData = nanmean(behavior_data,1);
    semData = nanstd(behavior_data,0,1)./sqrt(nSub);


    h = plot(list_block+1, meanData,...
        'linestyle', 'none',...
        'linewidth', 2,...
        'marker', 'o',...
        'markersize', 16,...
        'markeredgecolor','k',...
        'markerfacecolor', [0.5,0.5,0.5]);
    h_data(2) = h;

    errorbar(list_block+1, meanData, semData,....
        'linestyle', 'none',...
        'linewidth', 2,...
        'color', 'k');

    hold off

    set(gca, 'fontsize', 28, 'linewidth', 2);

    xlim([0.5, 1+nBlock+0.5]);

    switch data_type
        case {'pChoice'}
            ylim([40,100]);
            set(gca,...
                'YTick', [40:20:100]);
            ylabel('Learning performance (%)');
        case {'happiness'}
            ylim([30,70]);
            set(gca,...
                'YTick', [30:20:70]);
            ylabel('Happiness');
    end

    set(gca,...
        'XTick', list_block+1,...
        'XTickLabel', list_block);

    xlabel('Play number');



    title(list_title_name{v});

    legend(h_data, {'Practice', 'Included plays'},...
        'fontsize', 24,...
        'location', 'SouthEast');

    % output figure
    fig_file = fullfile(dirFig, sprintf('%s_play_%s', data_type, list_dataset{v,1}));
    print(fig_file, '-dpdf');

end






%% SM: learning trajectory: group, PC1, PC2
list_trial = [1:30];

% split_type = 'group';
% split_type = 'PC1';
split_type = 'PC2';
% split_type = 'PC3';

switch split_type
    case {'group'}
        list_color = {
            [1.0000    0.2    0.2]; % light red
            [0.4,0.4,0.4]; % dark gray
            };
        text_legend = {
            'MDE: model';
            'MDE: data';
            'Control: model';
            'Control: data';
            };
        text_title = 'Group';
    case {'PC1'}
        list_color = {
            [0.8320, 0.3672, 0];
            [0.4,0.4,0.4]; % dark gray
            };
        text_legend = {
            'High: model';
            'High: data';
            'Low: model';
            'Low: data';
            };
        text_title = 'General depression dimension';
    case {'PC2'}
        list_color = {
            [0, 0.4453, 0.6953];
            [0.4,0.4,0.4]; % dark gray
            };
        text_legend = {
            'High: model';
            'High: data';
            'Low: model';
            'Low: data';
            };
        text_title = 'Motivation-anxiety dimension';

end


yData = [];
yData_model = [];

dummy_group = [];

list_method = {'pca'};
nMethod = numel(list_method);

list_rotation = {'none'};
nRotation = numel(list_rotation);

factor_score.pca.none = [];
for v = 1:2

    list_block = list_version{v,2};
    nBlock = numel(list_block);
    nSurvey_max = list_version{v,5};

    %%%%% factor scores %%%%%
    for idx_method = 1:nMethod

        % method_name
        method_name = list_method{idx_method};

        for idx_rotation = 1:nRotation

            % rotation_type
            rotation_type = list_rotation{idx_rotation};

            data_score = allData{v}.factor_score.(method_name).(rotation_type);
            data_score = nanmean(data_score,3); % average across time

            % mergeData
            factor_score.(method_name).(rotation_type) = [...
                factor_score.(method_name).(rotation_type);
                data_score];

        end
    end

    % data
    behavior_data = nanmean(allData{v}.behavior.choice_pGood_smooth(:,list_trial,:),3);
    yData = [yData; behavior_data];

    % model
    model_data = nanmean(allData{v}.model_learning{1}.choice_pGood(:,list_trial,:), 3);
    yData_model = [yData_model; model_data];


    nSub = size(behavior_data,1);
    dummy_group = [dummy_group; ones(nSub,1)*(v-2)*-1];


end
pca_data = factor_score.pca.none;
pc1 = pca_data(:,1);
pc2 = pca_data(:,2);
% pc3 = pca_data(:,3);

switch split_type
    case {'group'}
        q_val = dummy_group;
    case {'PC1'}
        q_val = pc1;
    case {'PC2'}
        q_val = pc2;
    case {'PC3'}
        q_val = pc3;
end





clear h_data nSub_group
figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*0.8;
fg.pp(4) = fg.pp(4)*1;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on

subject_data = yData;
subject_data = subject_data*100;

subject_data_model = yData_model;
subject_data_model = subject_data_model*100;

% list_cutoff = prctile(q_val, [0:20:100]); % 20%
val_median = median(q_val);

data_category = cell(2,1);
idx = 0;
for g = 1:2

    switch g
        case {1}
            switch split_type
                case {'group'}
                    idx_select = (q_val==1);
                otherwise
                    idx_select = (q_val>val_median);
            end
        case {2}
            switch split_type
                case {'group'}
                    idx_select = (q_val==0);
                otherwise
                    idx_select = (q_val<=val_median);
            end
    end
    current_data = subject_data(idx_select,:);
    data_category{g} = current_data;

    nSub = size(current_data,1);
    nSub_group(g) = nSub;

    meanData = nanmean(current_data,1);
    semData = nanstd(current_data,0,1)./sqrt(nSub);


    current_data_model = subject_data_model(idx_select,:);
    meanData_model = nanmean(current_data_model,1);


    %%%%% model %%%%%
    [hl] = plot(list_trial, meanData_model,...
        'Color', list_color{g},...
        'LineStyle', '--',...
        'LineWidth', 2);

    idx = idx + 1;
    h_data(idx) = hl;


    %%%%% data %%%%%
    [hl, hp] = boundedline(...
        list_trial, meanData, semData,...
        'alpha');

    set(hl,...
        'Linesmoothing', 'on',...
        'Color', list_color{g},...
        'LineStyle', '-',...
        'LineWidth', 4);

    set(hp,...
        'Linesmoothing', 'on',...
        'FaceColor', list_color{g});

    idx = idx + 1;
    h_data(idx) = hl;


end
set(gca,'fontsize', 28, 'linewidth', 2);
ylabel('Learning performance (%)');
xlim([0,31]);

yrange = [40,100];
ylim(yrange);
xlabel('Trial number');
set(gca,'XTick',[0:10:30],...
    'YTick',[yrange(1):20:yrange(2)]);


% title(text_title,'fontsize',24);
h_legend = legend(h_data, text_legend,...
    'fontsize', 24,...
    'location', 'SouthEast');



% output figure
fig_file = fullfile(dirFig, sprintf('%s_behavior_trajectory_learning_%s', dataset_name, split_type));
print(fig_file, '-dpdf');
















%% supplementary fig: correlation between model-free and model parameter
list_color = {
    [1.0000    0.2    0.2]; % light red
    [0.4,0.4,0.4]; % dark gray
    };
list_marker = {
    '^';
    'o';
    };


list_type_behavior = {'pGood', 'avgHappy'};
list_type_param = {'rewSen', 'baselineMood'};
for idx_type = 1:2
    for v = 1:2

        list_block = list_version{v,2};

        figure;
        fg = fig_setting_default();
        fg.pp(3) = fg.pp(3)*1.2;
        fg.pp(4) = fg.pp(4)*1.2;
        set(gcf,...
            'Position',fg.pp,...
            'PaperPosition', fg.pp,...
            'PaperSize', fg.pp([3:4]));
        set(gcf, 'PaperPositionMode', 'Auto');
        hold on


        switch idx_type
            case {1}
                xData = allData{v}.model_learning{1}.parameter(:,2);
                yData = nanmean(allData{v}.behavior.choice_pGood_average,2)*100;
            case {2}
                xData = [nanmean(allData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)];
                yData = nanmean(allData{v}.behavior.happiness_mean,2);
        end

        [reg_beta] = glmfit(xData, yData);
        xval = [min(xData), max(xData)];
        yval = glmval(reg_beta, xval, 'identity');
        plot(xval, yval,...
            'linestyle', '-',...
            'linewidth', 4,...
            'color', list_color{v});

        h = plot(xData, yData,...
            'linestyle', 'none',...
            'linewidth', 0.5,...
            'marker', list_marker{v},...
            'markersize', 10,...
            'MarkerEdgeColor', 'w',...
            'MarkerFaceColor', list_color{v});

        hold off
        set(gca,'fontsize', 32, 'linewidth', 2);

        switch idx_type
            case {1}
                xlabel('Reward sensitivity (D_{small})');
                xlim([-80, 0]);
                set(gca,'xtick',[-80:20:0]);

                ylabel('Learning performance (%)');
                ylim([40,100]);
                set(gca,'ytick',[40:20:100]);
            case {2}
                xlabel('Baseline mood (w_{0})');
                xlim([0,100]);
                set(gca,'xtick',[0:25:100]);

                ylabel('Momentary mood');
                ylim([0,100]);
                set(gca,'ytick',[0:25:100]);

        end

        switch v
            case {1}
                group_name = 'MDE';
            case {2}
                group_name = 'Control';
        end
        title(group_name);


        [rho,pval] = corr(xData, yData, 'type', 'spearman');
        if pval<0.001
            text_rho = sprintf('%.2f', rho);
            text_rho_pval = sprintf('$\\rho=%s$\n$P<0.001$', text_rho);
        else
            text_rho = sprintf('%.2f', rho);
            text_pval = sprintf('%.3f', pval);
            text_rho_pval = sprintf('$\\rho=%s$\n$P=%s$', text_rho, text_pval);
        end
        xrange = xlim;
        yrange = ylim;

        switch idx_type
            case {1}
                text(min(xrange)+range(xrange)*0.03, min(yrange)+range(yrange)*0.03, text_rho_pval,...
                    'fontsize', 30,...
                    'HorizontalAlignment', 'left',...
                    'VerticalAlignment', 'bottom',...
                    'interpreter', 'latex');
            case {2}
                text(max(xrange)-range(xrange)*0.28, min(yrange)+range(yrange)*0.03, text_rho_pval,...
                    'fontsize', 30,...
                    'HorizontalAlignment', 'left',...
                    'VerticalAlignment', 'bottom',...
                    'interpreter', 'latex');
        end



        fig_file = sprintf('%s_corr_model_behavior_%s_%s_%s',...
            dataset_name, list_type_param{idx_type}, list_type_behavior{idx_type}, group_name);
        fig_file = fullfile(dirFig, fig_file);
        print(fig_file, '-dpdf');


    end
end





%% SM: learning trajectory over months

v=3;

% data
behavior_data = allData{v}.behavior.choice_pGood_smooth;
subject_data = behavior_data*100;
nBlock = size(subject_data,3);
nTrial = size(subject_data,2);
list_trial = [1:nTrial];

% model
model_data = allData{v}.model_learning{2}.choice_pGood;
subject_data_model = model_data*100;




figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*2.5;
fg.pp(4) = fg.pp(4)*0.9;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');


for b = 1:nBlock

    clear h_data

    subplot(1, nBlock, b);
    fg = fig_setting_default();

    hold on

    current_data = subject_data(:,:,b);

    nSub = size(current_data,1);

    meanData = nanmean(current_data,1);
    semData = nanstd(current_data,0,1)./sqrt(nSub);


    current_data_model = subject_data_model(:,:,b);
    meanData_model = nanmean(current_data_model,1);


    %%%%% model %%%%%
    [hl] = plot(list_trial, meanData_model,...
        'Color', 'k',...
        'LineStyle', '--',...
        'LineWidth', 2);

    h_data(1) = hl;


    %%%%% data %%%%%
    [hl, hp] = boundedline(...
        list_trial, meanData, semData,...
        'alpha');

    set(hl,...
        'Linesmoothing', 'on',...
        'Color', 'k',...
        'LineStyle', '-',...
        'LineWidth', 4);

    set(hp,...
        'Linesmoothing', 'on',...
        'FaceColor', 'k');

    h_data(2) = hl;

    hold off


    % legend
    if b==1
        legend(h_data, {'Model', 'Data'},...
            'fontsize', 20,...
            'location', 'SouthEast');

        ylabel('Learning performance (%)');
    else
        % ax = gca;
        % ax.YAxis.Visible = 'off';
    end

    set(gca,'fontsize', 24, 'linewidth', 2);
    
    xlim([0,31]);

    yrange = [40,100];
    ylim(yrange);
    xlabel('Trial number');
    set(gca,'XTick',[0:10:30],...
        'YTick',[yrange(1):20:yrange(2)]);

    text_title = sprintf('Month %d', b);
    title(text_title,'fontsize',20);
    

end

% output figure
fig_file = fullfile(dirFig, sprintf('%s_behavior_trajectory_learning_montly', dataset_name));
print(fig_file, '-dpdf');
















%% SM: happiness trajectory, example
list_group = {
    'MDE example participant';
    'Control example participant';
    };

subname_select = {
    '1934';
    '0410';
    };
subid_select = [
    find(strcmp(allData{1}.sublist, subname_select(1)));
    find(strcmp(allData{2}.sublist, subname_select(2)));
    ];


list_color = {
    [1.0000    0.2    0.2]; % light red
    [0.4,0.4,0.4]; % dark gray
    };
list_marker = {
    '^';
    'o';
    };
clear h_data
figure;
fg = fig_setting_default();
fg.pp(3) = fg.pp(3)*2;
fg.pp(4) = fg.pp(4)*1;
set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');
hold on

for i = 1:6
    xData = [i*5+0.5, i*5+0.5];
    yData = [0,100];
    plot(xData, yData,...
        'linestyle', '--',...
        'linewidth', 2,...
        'color', 'k');
end

clear group_data h_data
for v = 1:2

    subject_data = allData{v}.behavior.happiness(subid_select(v),:,:);
    subject_data = subject_data(:);

    model_data = allData{v}.model_happiness_raw{1}.trial_happiness_pred(subid_select(v),:,:);
    model_data = model_data(:);

    idx_notnan = ~isnan(subject_data);

    subject_data = subject_data(idx_notnan);
    model_data = model_data(idx_notnan);

    % subject_data = subject_data(1:30);
    % model_data = model_data(1:30);

    nRating = numel(subject_data);
    nBlock = nRating/5;
    blockno = ceil([1:nRating]/5);
    xData = [1:nRating];
    label_xtick = mod([1:nRating]-1,5)+1;
    yData = subject_data;
    yData_model = model_data;

    %%%%% data %%%%%
    for b = 1:nBlock

        idx_block = (blockno==b);
        current_xData = xData(idx_block);
        current_yData = yData(idx_block);
        current_yData_model = yData_model(idx_block);

        % model
        plot(current_xData, current_yData,...
            'LineStyle', '-',...
            'LineWidth', 4,...
            'color', list_color{v});

        % data
        h = plot(current_xData, current_yData_model,...
            'linestyle', 'none',...
            'linewidth', 2,...
            'marker', list_marker{v},...
            'markersize', 12,...
            'MarkerFaceColor', list_color{v},...
            'markeredgecolor', 'k');



    end

    h_data(v) = h;

end
set(gca,'fontsize', 28, 'linewidth', 2);
ylabel('Momentary mood');
xlim([0,36]);

yrange = [0,100];
ylim(yrange);
xlabel('Rating for each play');
set(gca, ...
    'XTick',[3,8,13,18,23,28,33],...
    'XTickLabel', {'Play 1', 'Play 2', 'Play 3', 'Play 4', 'Play 5', 'Play 6', 'Play 7'});

legend(h_data, list_group,...
    'fontsize', 28,...
    'location', 'SouthWest');
title('Example participants');

% output figure
fig_file = fullfile(dirFig, sprintf('%s_behavior_trajectory_happiness_example', dataset_name));
print(fig_file, '-dpdf');



%% SM: correlation between PC and questionnaire
survey_total = [];
pca_data = [];

method_name = 'pca';
rotation_type = 'none';

for v = 1:2

    %%%%% factor scores %%%%%
    data_score = matchData{v}.factor_score.(method_name).(rotation_type);
    data_score = nanmean(data_score,3); % average across time

    % mergeData
    pca_data = [...
        pca_data;
        data_score];

    %%%%% survey total %%%%%
    temp_survey = [nanmean(matchData{v}.questionnaire.PHQ_total,2),...
        nanmean(matchData{v}.questionnaire.MASQ_anhedonic_depression,2),...
        nanmean(matchData{v}.questionnaire.GAD_total,2),...
        nanmean(matchData{v}.questionnaire.AMI_behavioral,2)];
    survey_total = [survey_total; temp_survey];

end

[rho,pval] = corr(survey_total, pca_data, 'type', 'pearson')

list_color_survey = {
    [251,180,174]/255;
    [179,205,227]/255;
    [204,235,197]/255;
    [222,203,228]/255;
    };
for i = 1:2

    current_rho = rho(:,i);
    current_pval = pval(:,i);

    figure;
    fg = fig_setting_default();
    % fg.pp(3) = fg.pp(3)*0.8;

    set(gcf,...
        'Position',fg.pp,...
        'PaperPosition', fg.pp,...
        'PaperSize', fg.pp([3:4]));
    set(gcf, 'PaperPositionMode', 'Auto');

    hold on
    for idx_survey = 1:4

        h = bar(idx_survey, current_rho(idx_survey),...
            'barwidth',0.4,'linewidth',2);

        h.FaceColor = list_color_survey{idx_survey};
        h.EdgeColor = 'k';

    end
    hold off

    set(gca,'fontsize',24,'linewidth',2);
    xlim([0.5,4.5]);
    ylim([-1,1]);
    set(gca, 'YTick', [-01:0.5:1]);

    xlabel(sprintf('\n'));
    ylabel('Pearson correlation');

    % pval
    for idx_survey = 1:4

        xpos = idx_survey;
        if current_rho(idx_survey)>0
            ypos = current_rho(idx_survey)+0.08;
        else
            ypos = current_rho(idx_survey)-0.08;
        end

        if current_pval(idx_survey)<0.001
            text_pval = 'p<0.001';
        elseif current_pval(idx_survey)<0.01
            text_pval = sprintf('p=%.3f', current_pval(idx_survey));
        else
            text_pval = sprintf('p=%.2f', current_pval(idx_survey));
        end

        text(xpos, ypos, text_pval,...
            'fontsize', 20,...
            'HorizontalAlignment', 'Center',...
            'VerticalAlignment', 'middle');


    end

    % xticklabel
    set(gca,'XTick',[1:4],'XTickLabel',{});
    text_xticklabel = {
        sprintf('PHQ');
        sprintf('MASQ\nanhedonia');
        sprintf('GAD');
        sprintf('AMI\nbehavioral')};
    yrange = ylim;

    for idx_survey = 1:4

        xpos = idx_survey;
        ypos = min(yrange) - (max(yrange)-min(yrange))*0.02;
        xticklabel_size = 24;
        text(xpos, ypos, text_xticklabel{idx_survey},...
            'fontsize', xticklabel_size,...
            'HorizontalAlignment', 'Center',...
            'VerticalAlignment', 'top');
    end

    fig_file = fullfile(dirFig, sprintf('%s_questionnaire_pc%d',dataset_name, i));
        print(fig_file, '-dpdf');


end



%% SM: correlation between parameters

%%%%% dense: match %%%%%
dense_param = [];

% mde
v = 1;
list_block = list_version{v,2};
temp_param = [matchData{v}.model_learning{1}.parameter(:,1),... % learning rate
    matchData{v}.model_learning{1}.parameter(:,2),... % rewSen
    [nanmean(matchData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)],... % baseline mood
    matchData{v}.model_happiness_raw{1}.parameter(:,end-2),... % ev
    matchData{v}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe
dense_param = [dense_param;temp_param];
mean(temp_param(:,5))
signrank(temp_param(:,5))

% control
v = 2;
list_block = list_version{v,2};
temp_param = [matchData{v}.model_learning{1}.parameter(:,1),... % learning rate
    matchData{v}.model_learning{1}.parameter(:,2),... % rewSen
    [nanmean(matchData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)],... % baseline mood
    matchData{v}.model_happiness_raw{1}.parameter(:,end-2),... % ev
    matchData{v}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe
dense_param = [dense_param;temp_param];
mean(temp_param(:,5))
signrank(temp_param(:,5))



mean(dense_param(:,5))
signrank(dense_param(:,5))

[rho,pval] = corr(dense_param(:,1), dense_param(:,[3,5]), 'type', 'spearman')
[rho,pval] = corr(dense_param(:,2), dense_param(:,[3,5]), 'type', 'spearman')



%%%%% dense: nonmatch %%%%%
dense_param = [];

% mde
v = 1;
list_block = list_version{v,2};
temp_param = [nonmatchData{v}.model_learning{1}.parameter(:,1),... % learning rate
    nonmatchData{v}.model_learning{1}.parameter(:,2),... % rewSen
    [nanmean(nonmatchData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)],... % baseline mood
    nonmatchData{v}.model_happiness_raw{1}.parameter(:,end-2),... % ev
    nonmatchData{v}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe
dense_param = [dense_param;temp_param];

% control
v = 2;
list_block = list_version{v,2};
temp_param = [nonmatchData{v}.model_learning{1}.parameter(:,1),... % learning rate
    nonmatchData{v}.model_learning{1}.parameter(:,2),... % rewSen
    [nanmean(nonmatchData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)],... % baseline mood
    nonmatchData{v}.model_happiness_raw{1}.parameter(:,end-2),... % ev
    nonmatchData{v}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe
dense_param = [dense_param;temp_param];

mean(dense_param(:,5))
signrank(dense_param(:,5))

[rho,pval] = corr(dense_param(:,1), dense_param(:,[3,5]), 'type', 'spearman')
[rho,pval] = corr(dense_param(:,2), dense_param(:,[3,5]), 'type', 'spearman')



%%%%% monthly %%%% 
clear monthly_param
monthly_param = [nonmatchData{3}.model_learning{1}.parameter(:,1),... % learning rate
    nonmatchData{3}.model_learning{1}.parameter(:,2),... % rewSen
    [nanmean(nonmatchData{3}.model_happiness_raw{1}.parameter(:,1+[1:5]),2)],... % baseline mood
    nonmatchData{3}.model_happiness_raw{1}.parameter(:,end-2),... % ev
    nonmatchData{3}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe

mean(monthly_param(:,5))
signrank(monthly_param(:,5))

[rho,pval] = corr(monthly_param(:,1), monthly_param(:,[3,5]), 'type', 'spearman')
[rho,pval] = corr(monthly_param(:,2), monthly_param(:,[3,5]), 'type', 'spearman')







%% supplementary fig: replication of between-participant analysis on monthly
list_method = {'efa', 'pca'};
nMethod = numel(list_method);

list_rotation = {'none', 'oblimin'};
nRotation = numel(list_rotation);


factor_score.efa.none = [];
factor_score.efa.oblimin = [];
factor_score.pca.none = [];
factor_score.pca.oblimin = [];



demo = [];
dummy_group = [];
all_param = [];
all_behavior = [];

isCurrentMDE = [];
isPastMDE = [];
isMDE = [];

isRecurrent = [];
isSingle = [];

isAntidepressant = [];
isAntianxiety = [];
isMedicated = [];
isUnmedicated = [];

survey_total = [];

v = 3;

list_block = list_version{v,2};

nSub = numel(longitudinalData{v}.sublist);

%%%%% factor scores %%%%%
for idx_method = 1:nMethod

    % method_name
    method_name = list_method{idx_method};

    for idx_rotation = 1:nRotation

        % rotation_type
        rotation_type = list_rotation{idx_rotation};

        data_score = longitudinalData{v}.factor_score.(method_name).(rotation_type);
        data_score = nanmean(data_score,3); % average across time

        % mergeData
        factor_score.(method_name).(rotation_type) = [...
            factor_score.(method_name).(rotation_type);
            data_score];

    end
end

%%%%% survey total %%%%%
temp_survey = [nanmean(longitudinalData{v}.questionnaire.PHQ_total,2),...
    nanmean(longitudinalData{v}.questionnaire.MASQ_anhedonic_depression,2),...
    nanmean(longitudinalData{v}.questionnaire.GAD_total,2),...
    nanmean(longitudinalData{v}.questionnaire.AMI_behavioral,2)];
survey_total = [survey_total; temp_survey];


% scid_info
% 1 or 0
isSCID = longitudinalData{v}.scid.completed;
isCurrentMDE = [isCurrentMDE; longitudinalData{v}.scid.mde_current];
isPastMDE = [isPastMDE; longitudinalData{v}.scid.mde_past];
isMDE = double((isCurrentMDE==1) | (isPastMDE==1));

isRecurrent = [isRecurrent; longitudinalData{v}.scid.isRecurrent];
isSingle = [isSingle; double(longitudinalData{v}.scid.isRecurrent==0)];

isAntidepressant = [isAntidepressant; longitudinalData{v}.redcap_info.antidepressant];
isAntianxiety = [isAntianxiety; longitudinalData{v}.redcap_info.antianxiety];

isMedicated = [isMedicated; double(longitudinalData{v}.redcap_info.antidepressant==1 | longitudinalData{v}.redcap_info.antianxiety==1)];
isUnmedicated = [isUnmedicated; double(longitudinalData{v}.redcap_info.antidepressant==0 & longitudinalData{v}.redcap_info.antianxiety==0)];


demo = [demo;
    [longitudinalData{v}.demographics.age,...
    longitudinalData{v}.demographics.gender==1,...
    longitudinalData{v}.demographics.education]];

% parameter
temp_param = [longitudinalData{v}.model_learning{1}.parameter(:,1),... % learning rate
    longitudinalData{v}.model_learning{1}.parameter(:,2),... % rewSen
    [nanmean(longitudinalData{v}.model_happiness_raw{1}.parameter(:,1+list_block),2)],... % baseline mood
    longitudinalData{v}.model_happiness_raw{1}.parameter(:,end-2),... % ev
    longitudinalData{v}.model_happiness_raw{1}.parameter(:,end-1)]; % rpe


all_param = [all_param;temp_param];


% behavior
temp_behavior = [nanmean(longitudinalData{v}.behavior.choice_pGood_average,2),... % p(good)
    nanmean(longitudinalData{v}.behavior.happiness_mean,2)]; % mean happiness

all_behavior = [all_behavior; temp_behavior];



% converting dummy to 1 or -1
isCurrentMDE = isCurrentMDE*2-1;
isPastMDE = isPastMDE*2-1;
isMDE = isMDE*2-1;

isRecurrent = isRecurrent*2-1;
isSingle = isSingle*2-1;

isAntidepressant = isAntidepressant*2-1;
isAntianxiety = isAntianxiety*2-1;

isMedicated = isMedicated*2-1;
isUnmedicated = isUnmedicated*2-1;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% regresssion: y ~ factor_score + dummy %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% yData = all_param(:,1); % learning rate
yData = all_param(:,2); % rewSen
% yData = all_param(:,3); % baseline mood
% yData = all_param(:,4); % ev
% yData = all_param(:,5); % rpe

pca_data = factor_score.pca.none;
% pca_data = factor_score.efa.oblimin;


pc1 = pca_data(:,1);
pc2 = pca_data(:,2);

pc3 = pca_data(:,3);



%%%%% keep SCID subjects %%%%%
idx_include = (isSCID==1);

dummy_group = isMDE(idx_include);
yData = yData(idx_include);
pc1 = pc1(idx_include);
pc2 = pc2(idx_include);
pc3 = pc3(idx_include);
demo = demo(idx_include,:);

tabulate(isMDE(idx_include));
tabulate(isCurrentMDE(idx_include))
tabulate(isPastMDE(idx_include))





%%%%%%%%%%%%%%%%%%%%%%%
%%%%% 2 PC/factor %%%%%
%%%%%%%%%%%%%%%%%%%%%%%
%%%%% pc1, pc2 %%%%%
% pc1_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc1);
yval = glmval(reg_beta, dummy_group, 'identity');
pc1_residual = pc1 - yval;

% pc2_residual
[reg_beta,dev,stats] = glmfit(dummy_group, pc2);
yval = glmval(reg_beta, dummy_group, 'identity');
pc2_residual = pc2 - yval;



% standardization
xData = [pc1, pc2,...
    pc1_residual, pc2_residual];
xData = [xData, demo];


% zscored pc, demo
nSub = size(xData,1);
xData = (xData - repmat(nanmean(xData,1),nSub,1)) ./ repmat(nanstd(xData,0,1),nSub,1);


% mean-center dummies:
% 1) let the constant as the averaged effect across subjects
% 2) let main effect of PC1 and PC2 as the averaged effects across subjects
% in a interaction model
xData = [xData, dummy_group-repmat(nanmean(dummy_group,1), nSub, 1)];


% regression
tbl = array2table(...
    [yData, xData],...
    'VariableNames',...
    {'yData',...
    'pc1', 'pc2',...
    'pc1_residual', 'pc2_residual',...
    'age', 'gender', 'education',...
    'dummy_group'});



%%%%% main analysis on pc, including dummy_group (MDD or control)
model_dummy = fitlm(tbl, 'yData ~ dummy_group + age + gender + education')
model_dummy_pcresidual = fitlm(tbl, 'yData ~ pc1_residual + pc2_residual + dummy_group + age + gender + education')


% model comparison
LR = 2*(model_dummy_pcresidual.LogLikelihood - model_dummy.LogLikelihood) % has a X2 distribution with a df equals to number of constrained parameters
df = model_dummy_pcresidual.NumEstimatedCoefficients - model_dummy.NumEstimatedCoefficients
pval = 1 - chi2cdf(LR, df)


% regressor beta
% f1, f2, mdd_dummy
idx_reg = [2,3,7];

reg_beta = model_dummy_pcresidual.Coefficients.Estimate(idx_reg);
reg_se = model_dummy_pcresidual.Coefficients.SE(idx_reg);
reg_pval = model_dummy_pcresidual.Coefficients.pValue(idx_reg);

zval_diff = (reg_beta(1)-reg_beta(2))./sqrt(reg_se(1)^2+reg_se(2)^2);
if zval_diff>0
    pval_diff = 1-cdf('normal',zval_diff,0,1);
else
    pval_diff = cdf('normal',zval_diff,0,1);
end
comp_12_pval = [1,2,pval_diff]


clear result_summary
result_summary.beta = reg_beta;
result_summary.se = reg_se;
result_summary.p = reg_pval;
result_summary.pval_diff = [comp_12_pval];




%%%%% figure: bar %%%%%
yrange = [-8,4];
list_ytick = [-8:4:4];


clear h_data
yscale = max(yrange)-min(yrange);

list_color = {
    [0.8320, 0.3672, 0]
    [0, 0.4453, 0.6953];
    [1,1,1];
    };

nReg = numel(result_summary.beta);

figure;
fg = fig_setting_default();

fg.pp(3) = fg.pp(3)*1.2;
fg.pp(4) = fg.pp(4)*1.2;

set(gcf,...
    'Position',fg.pp,...
    'PaperPosition', fg.pp,...
    'PaperSize', fg.pp([3:4]));
set(gcf, 'PaperPositionMode', 'Auto');

hold on
for i = 1:nReg

    xData = i;
    yData = result_summary.beta(i);
    yData_sem = result_summary.se(i);
    yData_pval = result_summary.p(i);

    h = bar(xData, yData,...
        'linewidth', 2,...
        'barwidth', 0.35,...
        'facecolor', list_color{i},...
        'edgecolor', 'k');

    errorbar(xData, yData, yData_sem,...
        'linestyle', 'none',...
        'linewidth', 2,...
        'color', 'k',...
        'CapSize',16);


    pval = yData_pval;
    if pval<0.05
        if pval<0.001
            text_pval = 'P<0.001';
        elseif pval<0.01
            text_pval = sprintf('P=%.3f',pval);
        else
            text_pval = sprintf('P=%.2f',pval);
        end
        xpos = xData;

        if yData<0
            ypos = yData - yData_sem - yscale*0.05;
        elseif yData>0
            ypos = yData + yData_sem + yscale*0.05;
        end
        text(xpos, ypos, text_pval,...
            'fontsize',24,...
            'horizontalalignment', 'center',...
            'verticalalignment', 'middle',...
            'color', 'k');
    end


end

idx_sig = 0;
for i = 1:size(result_summary.pval_diff,1)

    pval_diff = result_summary.pval_diff(i,3);
    if pval_diff<0.05
        idx_sig = idx_sig + 1;
        if pval_diff<0.001
            text_pval = 'P<0.001';
        elseif pval_diff<0.01
            text_pval = sprintf('P=%.3f',pval_diff);
        else
            text_pval = sprintf('P=%.2f',pval_diff);
        end
        xpos = result_summary.pval_diff(i,[1,2]);
        ypos = max(max(result_summary.beta(xpos)+result_summary.se(xpos)),0)*[1,1] + yscale*(0.08*range(xpos));
        plot(xpos,ypos,...
            'linestyle', '-',...
            'linewidth', 4,...
            'color', 'k');
        text(mean(xpos), mean(ypos), text_pval,...
            'fontsize',24,...
            'horizontalalignment', 'center',...
            'verticalalignment', 'bottom',...
            'color', 'k');

    end
end

hold off
if nReg==3
    set(gca,'fontsize',28,'linewidth',2);
    xlabel(sprintf('\n\n'),'fontsize',28);
else
    set(gca,'fontsize',24,'linewidth',2);
    xlabel(sprintf('\n\n'),'fontsize',24);
end
ylabel('Regression coefficient');

xlim([0.5,nReg+0.5]);

ylim(yrange);
set(gca,'YTick',list_ytick);

set(gca,'XTick',[1:nReg],'XTickLabel',{});


text_xticklabel = {sprintf('General\ndepression\ndimension'),...
    sprintf('Motivation-anxiety\ncontrast\ndimension'),...
    sprintf('MDE\ndiagnosis')};


list_xShift = [-0.1, 0, 0.1];
for i = 1:nReg
    
    ypos = min(yrange) - (max(yrange)-min(yrange))*0.02;
    xpos = i + list_xShift(i);

    text(xpos, ypos, text_xticklabel{i},...
        'fontsize', 28,...
        'HorizontalAlignment', 'Center',...
        'VerticalAlignment', 'top');
end

% output figure
% fig_file = fullfile(dirFig, 'monthly_reg_mood_pca_acrossSubject');
fig_file = fullfile(dirFig, 'monthly_reg_learning_pca_acrossSubject');
print(fig_file, '-dpdf');





%% SM: parameter change over months
monthData = nonmatchData{3};

% rewSen
param_rewSen = monthData.model_learning{2}.parameter(:,2:6);
param_mood = monthData.model_happiness_raw{1}.parameter(:,2:6);

% param_rewSen = monthData.behavior.choice_pGood_average;
% param_mood = monthData.behavior.happiness_mean;

% param_rewSen = monthData.model_learning{3}.parameter(:,1:5);
% param_rewSen = monthData.model_learning{3}.parameter(:,6:10);



nSub = size(param_rewSen,1);
nMonth = size(param_rewSen,2);
subno = repmat([1:nSub]', 1, nMonth);
monthno = repmat([1:nMonth], nSub, 1);

T_data = array2table([param_rewSen(:), monthno(:), subno(:)],...
    'VariableNames', {'y', 'month', 'subject'});
model_rewSen = fitlme(T_data, 'y ~ month + (1+month|subject)')


T_data = array2table([param_mood(:), monthno(:), subno(:)],...
    'VariableNames', {'y', 'month', 'subject'});
model_mood = fitlme(T_data, 'y ~ month + (1+month|subject)')


diff_rewSen = abs(param_rewSen(:,2:end) - param_rewSen(:,1:end-1));
diff_mood = abs(param_mood(:, 2:end) - param_mood(:,1:end-1));

diff_subno = repmat([1:nSub]', 1, nMonth-1);
diff_monthno = repmat([1:nMonth-1], nSub, 1);

T_data = array2table([diff_rewSen(:), diff_monthno(:), diff_subno(:)],...
    'VariableNames', {'y', 'month', 'subject'});
model_rewSen = fitlme(T_data, 'y ~ month + (1+month|subject)')

T_data = array2table([diff_mood(:), diff_monthno(:), diff_subno(:)],...
    'VariableNames', {'y', 'month', 'subject'});
model_rewSen = fitlme(T_data, 'y ~ month + (1+month|subject)')


% change_param_rewSen = param_rewSen(:,2:end)-param_rewSen(:,1:end-1);

mean_diff_rewSen = nanmean(abs(param_rewSen(:,2:end)-param_rewSen(:,1:end-1)),2);
% mean_rewSen = nanmean(abs(param_rewSen),2);
% sd_rewSen = nanstd(abs(param_rewSen), 0, 2);
mean_rewSen = nanmean(param_rewSen,2);
sd_rewSen = nanstd(param_rewSen, 0, 2);
cv_rewSen = 100*(sd_rewSen./mean_rewSen);

mean_diff_mood = nanmean(abs(param_mood(:,2:end)-param_mood(:,1:end-1)),2);
mean_mood = nanmean(param_mood, 2);
sd_mood = nanstd(param_mood, 0, 2);
cv_mood = 100*(sd_mood./mean_mood);

mean(cv_rewSen)
mean(cv_mood)

mean(mean_diff_rewSen./sd_rewSen)
mean(mean_diff_mood./sd_mood)

mean(mean_diff_rewSen,1)
mean(mean_diff_mood,1)

% mean(nanstd(param_rewSen - repmat(nanmean(param_rewSen,2), 1, nMonth), 0, 2)) 
% mean(nanstd(param_mood - repmat(nanmean(param_mood,2), 1, nMonth), 0, 2))



figure;
subplot(1,2,1);
hist(cv_rewSen)
subplot(1,2,2);
hist(cv_mood)








%% SM: reliability: odd vs even
clear data_reliability
for v = 1:3

    sublist = nonmatchData{v}.sublist;
    nSub = numel(sublist);

    data_reliability{v}.sublist = sublist;

    version_data = list_version{v,1};
    list_block = list_version{v,2};
    nBlock = numel(list_block);
    nSurvey_max = list_version{v,5};

    factor_score = nonmatchData{v}.factor_score.pca.none;
    nComp = size(factor_score,2);
    pca_score = NaN(nSub,nSurvey_max,nComp);
    for i = 1:nComp
        for j = 1:nSurvey_max
        pca_score(:,j,i) = factor_score(:,i,j);
        end
    end


    %%%%% questionnaires %%%%%
    clear odd_q even_q
    switch version_data
        case {'depression_denseSampling_remote'}
            odd_q  = [1];
            even_q = [2];
        case {'community_remote'}
            odd_q  = [1, 3];
            even_q = [2];
        case {'depression_monthly_remote'}
            odd_q  = [1, 3, 5];
            even_q = [2, 4];
    end

    % merge
    for i = 1:2
        if i==1
            idx_select = odd_q;
        elseif i==2
            idx_select = even_q;
        end

        data_reliability{v}.symptom.phq(:,i) = nanmean(nonmatchData{v}.questionnaire.PHQ_total(:,idx_select),2);
        data_reliability{v}.symptom.gad(:,i) = nanmean(nonmatchData{v}.questionnaire.GAD_total(:,idx_select),2);
        data_reliability{v}.symptom.anhedonia(:,i) = nanmean(nonmatchData{v}.questionnaire.MASQ_anhedonic_depression(:,idx_select),2);
        data_reliability{v}.symptom.bami(:,i) = nanmean(nonmatchData{v}.questionnaire.AMI_behavioral(:,idx_select),2);
        data_reliability{v}.symptom.pc1(:,i) = nanmean(pca_score(:,idx_select,1),2);
        data_reliability{v}.symptom.pc2(:,i) = nanmean(pca_score(:,idx_select,2),2);
        data_reliability{v}.symptom.pc3(:,i) = nanmean(pca_score(:,idx_select,3),2);

    end

    %%%%% behavior & happiness %%%%%
    clear odd_play even_play
    switch version_data
        case {'depression_denseSampling_remote'}
            odd_play  = [1, 3, 5, 7];
            even_play = [2, 4, 6];
        case {'community_remote'}
            odd_play  = [1, 3, 5];
            even_play = [2, 4, 6];
        case {'depression_monthly_remote'}
            odd_play  = [1, 3, 5];
            even_play = [2, 4];
    end

    % merge
    for i = 1:2
        if i==1
            idx_select = odd_play;
        elseif i==2
            idx_select = even_play;
        end

        data_reliability{v}.behavior.choice_pGood_average(:,i) = nanmean(nonmatchData{v}.behavior.choice_pGood_average(:,idx_select),2);
        data_reliability{v}.behavior.mean_happiness(:,i) = nanmean(nonmatchData{v}.behavior.happiness_mean(:,idx_select),2);

    end

    %%%%% model: chocie %%%%%
    % merge
    model_name = 'hbi_RL_outcomeSmall_initSmall_distSmall_combined';
    for i = 1:2
        if i==1
            idx_select = odd_play;
            block_name = 'block_odd';
        elseif i==2
            idx_select = even_play;
            block_name = 'block_even';
        end

        block_model_name = sprintf('%s_%s', model_name, block_name);
        dirModel = fullfile('../../data/modelData', version_data, 'learning', block_model_name);
        filename = sprintf('mle_%s_group.mat', block_model_name);
        filename = fullfile(dirModel, filename);
        load(filename);

        param = cbm.model_info.subject.parameter;

        data_reliability{v}.model_choice.alpha(:,i) = param(:,1);
        data_reliability{v}.model_choice.rewSen(:,i) = param(:,2);

    end

    %%%%% model: happiness %%%%%
    clear odd_play even_play
    switch version_data
        case {'depression_denseSampling_remote'}
            odd_play  = [1, 3, 5, 7];
            even_play = [2, 4, 6];
        case {'community_remote'}
            odd_play  = [1, 3, 5];
            even_play = [2, 4, 6];
        case {'depression_monthly_remote'}
            odd_play  = [1, 3, 5];
            even_play = [2, 4];
    end

    % merge
    happiness_type = 'raw';
    model_name = 'hbi_happy_p_ppe_hbiRL_distSmall_combined';
    for i = 1:2
        if i==1
            idx_select = odd_play;
            block_name = 'block_odd';
        elseif i==2
            idx_select = even_play;
            block_name = 'block_even';
        end

        block_model_name = sprintf('%s_%s', model_name, block_name);
        dirModel = fullfile('../../data/modelData', version_data, 'happiness', happiness_type, block_model_name);
        filename = sprintf('mle_%s_%s_group.mat', happiness_type, block_model_name);
        filename = fullfile(dirModel, filename);
        load(filename);

        param = cbm.model_info.subject.parameter;
        param_baseline = param(:, 1+[1:numel(idx_select)]);

        data_reliability{v}.model_happiness.baseline(:,i) = nanmean(param_baseline,2);
        data_reliability{v}.model_happiness.w_p(:,i) = param(:,end-2);
        data_reliability{v}.model_happiness.w_ppe(:,i) = param(:,end-1);
        data_reliability{v}.model_happiness.gamma(:,i) = param(:,1);


    end


end



%%%%% combined dense sampling and monthly %%%%%
current_sublist = data_reliability{3}.sublist;
data_reliability{4}.sublist = current_sublist;

% symptoms
list_var = {
    'phq';
    'gad';
    'anhedonia';
    'bami';
    'pc1';
    'pc2';
    'pc3'};
nVar = numel(list_var);
for i = 1:nVar

    var_name = list_var{i};
    x1 = data_reliability{3}.symptom.(var_name);

    % select from dense sampling
    x2 = NaN(size(x1));
    for s = 1:numel(current_sublist)

        subname = current_sublist{s};
        idx_subject = strcmp(data_reliability{1}.sublist, subname);
        x2(s,:) = data_reliability{1}.symptom.(var_name)(idx_subject,:);

    end

    data_reliability{4}.symptom.(var_name) = (x1+x2)/2;


end

% behavior
list_var = {
    'choice_pGood_average';
    'mean_happiness'};
nVar = numel(list_var);
for i = 1:nVar

    var_name = list_var{i};
    x1 = data_reliability{3}.behavior.(var_name);

    % select from dense sampling
    x2 = NaN(size(x1));
    for s = 1:numel(current_sublist)

        subname = current_sublist{s};
        idx_subject = strcmp(data_reliability{1}.sublist, subname);
        x2(s,:) = data_reliability{1}.behavior.(var_name)(idx_subject,:);

    end

    data_reliability{4}.behavior.(var_name) = (x1+x2)/2;

end

% model_choice
list_var = {
    'alpha';
    'rewSen'};
nVar = numel(list_var);
for i = 1:nVar

    var_name = list_var{i};
    x1 = data_reliability{3}.model_choice.(var_name);

    % select from dense sampling
    x2 = NaN(size(x1));
    for s = 1:numel(current_sublist)

        subname = current_sublist{s};
        idx_subject = strcmp(data_reliability{1}.sublist, subname);
        x2(s,:) = data_reliability{1}.model_choice.(var_name)(idx_subject,:);

    end

    data_reliability{4}.model_choice.(var_name) = (x1+x2)/2;

end

% model_happiness
list_var = {
    'baseline';
    'w_p';
    'w_ppe';
    'gamma'};
nVar = numel(list_var);
for i = 1:nVar

    var_name = list_var{i};
    x1 = data_reliability{3}.model_happiness.(var_name);

    % select from dense sampling
    x2 = NaN(size(x1));
    for s = 1:numel(current_sublist)

        subname = current_sublist{s};
        idx_subject = strcmp(data_reliability{1}.sublist, subname);
        x2(s,:) = data_reliability{1}.model_happiness.(var_name)(idx_subject,:);

    end

    data_reliability{4}.model_happiness.(var_name) = (x1+x2)/2;

end







%%%%%%%%%%%%%%%%%%%%
%%%%% symptoms %%%%%
%%%%%%%%%%%%%%%%%%%%
list_var = {
    'phq';
    'anhedonia';
    'gad';
    'bami';
    'pc1';
    'pc2';
    'pc3'};
nVar = numel(list_var);

for v = 1:4
    for i = 1:nVar

        var_name = list_var{i};
        current_data = data_reliability{v}.symptom.(var_name);

        % test-retest reliability
        [rho,pval] = corr(current_data(:,1),current_data(:,2),...
            'type', 'pearson',...
            'rows', 'pairwise');

        % ICC(A,1): absolute agreement
        [icc_val] = ICC(current_data, '2-1');

        % summary
        fprintf('v=%d, %s, r=%.2f, icc=%.2f\n', v, var_name, rho, icc_val);

    end
    fprintf('\n');
end



%%%%%%%%%%%%%%%%%%
%%%%% choice %%%%%
%%%%%%%%%%%%%%%%%%
list_var = {
    'choice_pGood_average'};
nVar = numel(list_var);

for v = 1:4
    for i = 1:nVar

        var_name = list_var{i};
        current_data = data_reliability{v}.behavior.(var_name);

        % test-retest reliability
        [rho,pval] = corr(current_data(:,1),current_data(:,2),...
            'type', 'pearson',...
            'rows', 'pairwise');

        % ICC(A,1): absolute agreement
        [icc_val] = ICC(current_data, '2-1');

        % summary
        fprintf('v=%d, %s, r=%.2f, icc=%.2f\n', v, var_name, rho, icc_val);

    end
    fprintf('\n');
end

%%%%%%%%%%%%%%%%%%%%%
%%%%% happiness %%%%%
%%%%%%%%%%%%%%%%%%%%%
list_var = {
    'mean_happiness'};
nVar = numel(list_var);

for v = 1:4
    for i = 1:nVar

        var_name = list_var{i};
        current_data = data_reliability{v}.behavior.(var_name);

        % test-retest reliability
        [rho,pval] = corr(current_data(:,1),current_data(:,2),...
            'type', 'pearson',...
            'rows', 'pairwise');

        % ICC(A,1): absolute agreement
        [icc_val] = ICC(current_data, '2-1');

        % summary
        fprintf('v=%d, %s, r=%.2f, icc=%.2f\n', v, var_name, rho, icc_val);

    end
    fprintf('\n');
end

%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% model: choice %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%
list_var = {
    'rewSen';
    'alpha'};
nVar = numel(list_var);

for v = 1:4
    for i = 1:nVar

        var_name = list_var{i};
        current_data = data_reliability{v}.model_choice.(var_name);

        % test-retest reliability
        [rho,pval] = corr(current_data(:,1),current_data(:,2),...
            'type', 'pearson',...
            'rows', 'pairwise');

        % ICC(A,1): absolute agreement
        [icc_val] = ICC(current_data, '2-1');

        % summary
        fprintf('v=%d, %s, r=%.2f, icc=%.2f\n', v, var_name, rho, icc_val);

    end
    fprintf('\n');
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% model: happiness %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%
list_var = {
    'baseline';
    % 'w_p';
    'w_ppe'};
nVar = numel(list_var);

for v = 1:4
    for i = 1:nVar

        var_name = list_var{i};
        current_data = data_reliability{v}.model_happiness.(var_name);

        % test-retest reliability
        [rho,pval] = corr(current_data(:,1),current_data(:,2),...
            'type', 'pearson',...
            'rows', 'pairwise');

        % ICC(A,1): absolute agreement
        [icc_val] = ICC(current_data, '2-1');

        % summary
        fprintf('v=%d, %s, r=%.2f, icc=%.2f\n', v, var_name, rho, icc_val);

    end
    fprintf('\n');
end









list_var = {
    'choice_pGood_average';
    'mean_happiness'};
nVar = numel(list_var);

for v = 3
    for i = 1:nVar

        var_name = list_var{i};
        fprintf('v=%d, var=%s\n', v, var_name);

        current_data = data_reliability{v}.(var_name);
        [rho,pval] = corr(current_data,...
            'type', 'pearson',...
            'rows', 'pairwise');
        rho

    end
end


list_var = {
    'alpha';
    'rewSen'};
for v = 3
    for i = 1:2

        var_name = list_var{i};
        fprintf('v=%d, var=%s\n', v, var_name);

        current_data = data_reliability{v}.rl_param(:,:,i);
        [rho,pval] = corr(current_data,...
            'type', 'pearson',...
            'rows', 'pairwise');
        rho

    end
end


v = 1;
x1 = nanmean(data_reliability{v}.rl_param(:,[1:2:7],2),2);
x2 = nanmean(data_reliability{v}.rl_param(:,[2:2:7],2),2);
[rho,pval] = corr(x1,x2,...
    'type', 'pearson',...
    'rows', 'pairwise');
rho

v = 2;
x1 = nanmean(data_reliability{v}.rl_param(:,[1:2:6],2),2);
x2 = nanmean(data_reliability{v}.rl_param(:,[2:2:6],2),2);
[rho,pval] = corr(x1,x2,...
    'type', 'pearson',...
    'rows', 'pairwise');
rho

v = 3;
x1 = nanmean(data_reliability{v}.rl_param(:,[1:2:5],2),2);
x2 = nanmean(data_reliability{v}.rl_param(:,[2:2:5],2),2);
[rho,pval] = corr(x1,x2,...
    'type', 'pearson',...
    'rows', 'pairwise');
rho




list_var = {
    'phq';
    'gad';
    'anhedonia';
    'bami';
    'pc1';
    'pc2'};
nVar = numel(list_var);

v = 3;
for i = 1:nVar
    varname = list_var{i};
    x1 = nanmean(data_reliability{v}.(varname)(:,[1:2:end]),2);
    x2 = nanmean(data_reliability{v}.(varname)(:,[2:2:end]),2);
    [rho,pval] = corr(x1,x2,...
        'type', 'pearson',...
        'rows', 'pairwise');
    rho
end



