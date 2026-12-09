<!--
  Copyright (C) 2022 Nethesis S.r.l.
  SPDX-License-Identifier: GPL-3.0-or-later
-->
<template>
  <cv-grid fullWidth>
    <cv-row>
      <cv-column class="page-title">
        <h2>{{ $t("settings.title") }}</h2>
      </cv-column>
    </cv-row>
    <cv-row v-if="error.getConfiguration">
      <cv-column>
        <NsInlineNotification
          kind="error"
          :title="$t('action.get-configuration')"
          :description="error.getConfiguration"
          :showCloseButton="false"
        />
      </cv-column>
    </cv-row>
    <cv-row>
      <cv-column>
        <cv-tile light>
          <cv-form @submit.prevent="configureModule">
            <cv-text-input
              :label="$t('settings.zitadel_fqdn')"
              placeholder="zitadel.example.org"
              v-model.trim="host"
              class="mg-bottom"
              :invalid-message="$t(error.host)"
              :disabled="loading.getConfiguration || loading.configureModule"
              ref="host"
            >
            </cv-text-input>
            <cv-toggle
              value="letsEncrypt"
              :label="$t('settings.lets_encrypt')"
              v-model="isLetsEncryptEnabled"
              :disabled="loading.getConfiguration || loading.configureModule"
              class="mg-bottom"
            >
              <template slot="text-left">{{
                $t("settings.disabled")
              }}</template>
              <template slot="text-right">{{
                $t("settings.enabled")
              }}</template>
            </cv-toggle>
            <cv-toggle
              value="httpToHttps"
              :label="$t('settings.http_to_https')"
              v-model="isHttpToHttpsEnabled"
              :disabled="loading.getConfiguration || loading.configureModule"
              class="mg-bottom"
            >
              <template slot="text-left">{{
                $t("settings.disabled")
              }}</template>
              <template slot="text-right">{{
                $t("settings.enabled")
              }}</template>
            </cv-toggle>
            <h3 class="mg-bottom">{{ $t("settings.metrics_heading") }}</h3>
            <cv-toggle
              value="metricsEnabled"
              :label="$t('settings.metrics_enabled')"
              v-model="metricsEnabled"
              :disabled="loading.getConfiguration || loading.configureModule"
              class="mg-bottom"
            >
              <template slot="text-left">{{
                $t("settings.disabled")
              }}</template>
              <template slot="text-right">{{
                $t("settings.enabled")
              }}</template>
            </cv-toggle>
            <cv-text-input
              v-if="metricsEnabled"
              :label="$t('settings.metrics_drop_instruments')"
              v-model.trim="metricsDropInstruments"
              class="mg-bottom"
              :invalid-message="$t(error.metrics_drop_instruments)"
              :disabled="loading.getConfiguration || loading.configureModule"
              ref="metrics_drop_instruments"
            />
            <p v-if="metricsEnabled" class="mg-bottom">
              {{ $t("settings.metrics_drop_instruments_help") }}
            </p>
            <h3 class="mg-bottom">{{ $t("settings.ldap_heading") }}</h3>
            <cv-select
              v-model="ldapDomain"
              :label="$t('settings.ldap_domain')"
              :invalid-message="error.ldap_domain"
              :disabled="loading.getConfiguration || loading.configureModule"
              class="mg-bottom"
              ref="ldap_domain"
            >
              <cv-select-option value="">{{
                $t("settings.ldap_none")
              }}</cv-select-option>
              <cv-select-option
                v-for="domain in ldapDomainNames"
                :key="domain"
                :value="domain"
              >
                {{ domain }}
              </cv-select-option>
            </cv-select>
            <template v-if="ldapDomain">
              <p class="mg-bottom">{{ $t("settings.ldap_additional") }}</p>
              <NsCheckbox
                v-for="domain in ldapDomainNames.filter(
                  (name) => name !== ldapDomain
                )"
                :key="domain"
                :label="domain"
                :checked="ldapAdditional.includes(domain)"
                :disabled="loading.getConfiguration || loading.configureModule"
                @change="toggleAdditionalDomain(domain)"
              />
              <p v-if="!ldapTokenConfigured" class="mg-bottom">
                {{ $t("settings.ldap_token_help") }}
              </p>
            </template>
            <cv-row v-if="error.configureModule">
              <cv-column>
                <NsInlineNotification
                  kind="error"
                  :title="$t('action.configure-module')"
                  :description="error.configureModule"
                  :showCloseButton="false"
                />
              </cv-column>
            </cv-row>
            <NsButton
              kind="primary"
              :icon="Save20"
              :loading="loading.configureModule"
              :disabled="loading.getConfiguration || loading.configureModule"
              >{{ $t("settings.save") }}</NsButton
            >
          </cv-form>
        </cv-tile>
      </cv-column>
    </cv-row>
  </cv-grid>
</template>

<script>
import to from "await-to-js";
import { mapState } from "vuex";
import {
  QueryParamService,
  UtilService,
  TaskService,
  IconService,
  PageTitleService,
} from "@nethserver/ns8-ui-lib";

export default {
  name: "Settings",
  mixins: [
    TaskService,
    IconService,
    UtilService,
    QueryParamService,
    PageTitleService,
  ],
  pageTitle() {
    return this.$t("settings.title") + " - " + this.appName;
  },
  data() {
    return {
      q: {
        page: "settings",
      },
      urlCheckInterval: null,
      host: "",
      ldapDomain: "",
      metricsEnabled: false,
      metricsDropInstruments: "",
      ldapAdditional: [],
      ldapAvailable: [],
      ldapTokenConfigured: false,
      isLetsEncryptEnabled: false,
      isHttpToHttpsEnabled: true,
      loading: {
        getConfiguration: false,
        configureModule: false,
      },
      error: {
        getConfiguration: "",
        configureModule: "",
        host: "",
        ldap_domain: "",
        metrics_drop_instruments: "",
        lets_encrypt: "",
        http2https: "",
      },
    };
  },
  computed: {
    ldapDomainNames() {
      return [
        ...new Set([
          ...this.ldapAvailable.map((domain) => domain.name),
          ...this.ldapAdditional,
          ...(this.ldapDomain ? [this.ldapDomain] : []),
        ]),
      ].sort();
    },
    ...mapState(["instanceName", "core", "appName"]),
  },
  created() {
    this.getConfiguration();
  },
  beforeRouteEnter(to, from, next) {
    next((vm) => {
      vm.watchQueryData(vm);
      vm.urlCheckInterval = vm.initUrlBindingForApp(vm, vm.q.page);
    });
  },
  beforeRouteLeave(to, from, next) {
    clearInterval(this.urlCheckInterval);
    next();
  },
  methods: {
    toggleAdditionalDomain(domain) {
      if (this.ldapAdditional.includes(domain)) {
        this.ldapAdditional = this.ldapAdditional.filter(
          (name) => name !== domain
        );
      } else {
        this.ldapAdditional.push(domain);
      }
    },
    async getConfiguration() {
      this.loading.getConfiguration = true;
      this.error.getConfiguration = "";
      const taskAction = "get-configuration";
      const eventId = this.getUuid();

      // register to task error
      this.core.$root.$once(
        `${taskAction}-aborted-${eventId}`,
        this.getConfigurationAborted
      );

      // register to task completion
      this.core.$root.$once(
        `${taskAction}-completed-${eventId}`,
        this.getConfigurationCompleted
      );

      const res = await to(
        this.createModuleTaskForApp(this.instanceName, {
          action: taskAction,
          extra: {
            title: this.$t("action." + taskAction),
            isNotificationHidden: true,
            eventId,
          },
        })
      );
      const err = res[0];

      if (err) {
        console.error(`error creating task ${taskAction}`, err);
        this.error.getConfiguration = this.getErrorMessage(err);
        this.loading.getConfiguration = false;
        return;
      }
    },
    getConfigurationAborted(taskResult, taskContext) {
      console.error(`${taskContext.action} aborted`, taskResult);
      this.error.getConfiguration = this.$t("error.generic_error");
      this.loading.getConfiguration = false;
    },
    getConfigurationCompleted(taskContext, taskResult) {
      const config = taskResult.output;
      this.host = config.host;
      this.ldapDomain = config.ldap_domain || "";
      this.metricsEnabled = Boolean(config.metrics_enabled);
      this.metricsDropInstruments = (config.metrics_drop_instruments || []).join(", ");
      this.ldapAdditional = config.ldap_additional_domains || [];
      this.ldapAvailable = config.ldap_available || [];
      this.ldapTokenConfigured = Boolean(config.ldap_token_configured);
      this.isLetsEncryptEnabled = config.lets_encrypt;
      this.isHttpToHttpsEnabled = config.http2https;

      this.loading.getConfiguration = false;
      this.focusElement("host");
    },
    validateConfigureModule() {
      this.clearErrors(this);

      let isValidationOk = true;
      const instruments = this.metricsDropInstruments
        .split(",")
        .map((name) => name.trim())
        .filter((name) => name);
      if (instruments.some((name) => !/^[A-Za-z0-9_.*?/-]+$/.test(name))) {
        this.error.metrics_drop_instruments =
          "settings.metrics_drop_instruments_invalid";
        isValidationOk = false;
      }
      if (!this.host) {
        this.error.host = "common.required";

        if (isValidationOk) {
          this.focusElement("host");
        }
        isValidationOk = false;
      }
      return isValidationOk;
    },
    configureModuleValidationFailed(validationErrors) {
      this.loading.configureModule = false;
      let focusAlreadySet = false;

      for (const validationError of validationErrors) {
        const param = validationError.parameter;
        // set i18n error message
        this.error[param] = this.$t("settings." + validationError.error);

        if (!focusAlreadySet) {
          this.focusElement(param);
          focusAlreadySet = true;
        }
      }
    },
    async configureModule() {
      this.error.test_imap = false;
      this.error.test_smtp = false;
      const isValidationOk = this.validateConfigureModule();
      if (!isValidationOk) {
        return;
      }

      this.loading.configureModule = true;
      const taskAction = "configure-module";
      const eventId = this.getUuid();

      // register to task error
      this.core.$root.$once(
        `${taskAction}-aborted-${eventId}`,
        this.configureModuleAborted
      );

      // register to task validation
      this.core.$root.$once(
        `${taskAction}-validation-failed-${eventId}`,
        this.configureModuleValidationFailed
      );

      // register to task completion
      this.core.$root.$once(
        `${taskAction}-completed-${eventId}`,
        this.configureModuleCompleted
      );
      const res = await to(
        this.createModuleTaskForApp(this.instanceName, {
          action: taskAction,
          data: {
            host: this.host,
            ldap_domain: this.ldapDomain,
            ldap_additional_domains: this.ldapDomain
              ? this.ldapAdditional.filter(
                  (domain) => domain !== this.ldapDomain
                )
              : [],
            metrics_enabled: this.metricsEnabled,
            metrics_drop_instruments: this.metricsEnabled
              ? this.metricsDropInstruments
                  .split(",")
                  .map((name) => name.trim())
                  .filter((name) => name)
              : [],
            lets_encrypt: this.isLetsEncryptEnabled,
            http2https: this.isHttpToHttpsEnabled,
          },
          extra: {
            title: this.$t("settings.instance_configuration", {
              instance: this.instanceName,
            }),
            description: this.$t("settings.configuring"),
            eventId,
          },
        })
      );
      const err = res[0];

      if (err) {
        console.error(`error creating task ${taskAction}`, err);
        this.error.configureModule = this.getErrorMessage(err);
        this.loading.configureModule = false;
        return;
      }
    },
    configureModuleAborted(taskResult, taskContext) {
      console.error(`${taskContext.action} aborted`, taskResult);
      this.error.configureModule = this.$t("error.generic_error");
      this.loading.configureModule = false;
    },
    configureModuleCompleted() {
      this.loading.configureModule = false;

      // reload configuration
      this.getConfiguration();
    },
  },
};
</script>

<style scoped lang="scss">
@import "../styles/carbon-utils";
.mg-bottom {
  margin-bottom: $spacing-06;
}

.maxwidth {
  max-width: 38rem;
}
</style>
